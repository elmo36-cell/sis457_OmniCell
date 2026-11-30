using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WebOmnicell.Data;
using WebOmnicell.Models;
using WebOmnicell.Servicios;

namespace WebOmnicell.Controllers
{
    // Carrito de compras y compra en línea.
    public class CarritoController : Controller
    {
        // Formas de pago que acepta la web (Venta.tipoPago es texto libre en la base).
        private static readonly string[] TiposPago = { "Efectivo", "QR", "Transferencia", "Tarjeta" };

        private const string UsuarioWeb = "web";
        private const string ClaveUltimoPedido = "ultimoPedido";
        private const string TipoClienteWeb = "Consumidor Final";

        private readonly LabOmnicellContext _context;
        private readonly IWebHostEnvironment _entorno;
        private readonly CorreoServicio _correo;
        private readonly IConfiguration _config;

        public CarritoController(LabOmnicellContext context, IWebHostEnvironment entorno,
                                 CorreoServicio correo, IConfiguration config)
        {
            _context = context;
            _entorno = entorno;
            _correo = correo;
            _config = config;
        }

        // Página del carrito: cruza las líneas de la sesión con los productos activos.
        [HttpGet]
        public IActionResult Index()
        {
            return View(ArmarCarrito());
        }

        // Agrega unidades y vuelve a la página desde donde se hizo clic.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Agregar(int id, int cantidad, string? volver)
        {
            // Se comprueba en la base que el producto exista y siga activo.
            bool existe = _context.Pantalla.Any(x => x.id == id && x.estado == 1);

            if (existe)
                Carrito.Agregar(HttpContext.Session, id, cantidad);

            return Volver(volver);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Cambiar(int id, int cantidad)
        {
            // La página del carrito manda la cantidad en segundo plano y espera los
            // totales ya recalculados; el formulario normal sigue funcionando sin JS.
            bool enSegundoPlano = Request.Headers["X-Requested-With"].ToString() == "XMLHttpRequest";

            // Una cantidad vacía o ilegible no debe vaciar la línea: se rechaza.
            if (!ModelState.IsValid)
            {
                return enSegundoPlano ? BadRequest() : RedirectToAction(nameof(Index));
            }

            Carrito.Cambiar(HttpContext.Session, id, cantidad);

            if (!enSegundoPlano)
                return RedirectToAction(nameof(Index));

            var carrito = ArmarCarrito();
            var linea = carrito.Lineas.FirstOrDefault(x => x.Pantalla.id == id);

            return Json(new
            {
                cantidad = linea?.Cantidad ?? 0,
                subtotal = linea?.Subtotal ?? 0m,
                total = carrito.Total,
                unidades = carrito.Unidades,
                productos = carrito.Lineas.Count
            });
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Quitar(int id, string? volver)
        {
            Carrito.Quitar(HttpContext.Session, id);

            // Si ya no queda nada, siempre al carrito vacío; si no, de vuelta a la página
            // desde donde se quitó (el resumen del pago).
            if (Carrito.Unidades(HttpContext.Session) == 0)
                return RedirectToAction(nameof(Index));

            return Volver(volver);
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Vaciar()
        {
            Carrito.Vaciar(HttpContext.Session);
            return RedirectToAction(nameof(Index));
        }


        // ------------------------------- PAGO --------------------------------

        // Formulario de pago: datos del cliente, sucursal de retiro y tipo de pago.
        // Solo se ofrecen sucursales que tienen stock de todo el carrito.
        [HttpGet]
        public IActionResult Pagar(string? nitCi, bool buscar = false)
        {
            var carrito = ArmarCarrito();

            if (carrito.Lineas.Count == 0)
                return RedirectToAction(nameof(Index));

            var modelo = new CheckoutViewModel
            {
                Lineas = carrito.Lineas,
                TiposPago = TiposPago.ToList(),
                Sucursales = SucursalesConStock(carrito.Lineas)
            };

            if (modelo.Sucursales.Count > 0)
                modelo.IdSucursal = modelo.Sucursales[0].id;

            modelo.TipoPago = TiposPago[0];

            // "Consultar": avisa si el CI/NIT ya es cliente (solo nombre enmascarado).
            if (buscar && !string.IsNullOrWhiteSpace(nitCi))
                BuscarCliente(modelo, nitCi);

            return View(modelo);
        }

        // Confirma el pedido: crea el cliente si es nuevo, descuenta el stock de la
        // sucursal elegida y registra la venta con sus líneas.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult Pagar(CheckoutViewModel modelo)
        {
            var carrito = ArmarCarrito();

            if (carrito.Lineas.Count == 0)
                return RedirectToAction(nameof(Index));

            // Los precios y el total salen siempre de la base, nunca del formulario.
            modelo.Lineas = carrito.Lineas;
            modelo.TiposPago = TiposPago.ToList();
            modelo.Sucursales = SucursalesConStock(carrito.Lineas);

            modelo.NitCi = (modelo.NitCi ?? string.Empty).Trim();
            modelo.Nombres = (modelo.Nombres ?? string.Empty).Trim();
            modelo.PrimerApellido = (modelo.PrimerApellido ?? string.Empty).Trim();

            if (!TiposPago.Contains(modelo.TipoPago ?? string.Empty))
                ModelState.AddModelError(nameof(modelo.TipoPago), "Elige un tipo de pago de la lista.");

            var sucursal = modelo.Sucursales.FirstOrDefault(x => x.id == modelo.IdSucursal);

            if (sucursal == null)
            {
                ModelState.AddModelError(nameof(modelo.IdSucursal),
                    "La sucursal elegida no tiene stock de todos los productos.");
            }

            if (!ModelState.IsValid)
            {
                // Se mantiene el aviso de "cliente registrado" al reenviar el formulario.
                BuscarCliente(modelo, modelo.NitCi);
                return View(modelo);
            }

            // Se vuelve a leer el stock dentro de la transacción para no vender de más.
            using var transaccion = _context.Database.BeginTransaction();

            try
            {
                var cantidades = carrito.Lineas
                    .GroupBy(x => x.Pantalla.id)
                    .ToDictionary(g => g.Key, g => g.Sum(x => x.Cantidad));

                var idsProducto = cantidades.Keys.ToList();

                var inventarios = _context.Inventario
                    .Where(i => i.idSucursal == sucursal!.id &&
                                i.estado == 1 &&
                                idsProducto.Contains(i.idPantalla))
                    .ToList();

                foreach (var par in cantidades)
                {
                    var inventario = inventarios.FirstOrDefault(i => i.idPantalla == par.Key);

                    if (inventario == null || inventario.stockActual < par.Value)
                    {
                        ModelState.AddModelError(string.Empty,
                            "Ya no hay stock suficiente de uno de los productos en esa sucursal. " +
                            "Revisa el carrito o elige otra sucursal.");

                        return View(modelo);
                    }

                    inventario.stockActual -= par.Value;
                }

                // Cliente: si el CI/NIT ya existe se reutiliza; si no, se registra.
                var cliente = _context.Cliente.FirstOrDefault(x => x.nitCi == modelo.NitCi);

                if (cliente == null)
                {
                    cliente = new Cliente
                    {
                        nitCi = modelo.NitCi,
                        nombres = modelo.Nombres,
                        primerApellido = modelo.PrimerApellido,
                        segundoApellido = Vacio(modelo.SegundoApellido),
                        razonSocial = Vacio(modelo.RazonSocial),
                        telefono = modelo.Telefono,
                        direccion = Vacio(modelo.Direccion),
                        tipoCliente = TipoClienteWeb,
                        usuarioRegistro = UsuarioWeb,
                        fechaRegistro = DateTime.Now,
                        estado = 1
                    };

                    _context.Cliente.Add(cliente);
                    _context.SaveChanges();
                }

                // Vendedor del pedido: el configurado o el primero activo de la sucursal.
                int idEmpleado = _config.GetValue<int>("VentasWeb:EmpleadoId");

                if (idEmpleado == 0 || !_context.Empleado.Any(e => e.id == idEmpleado && e.estado == 1))
                {
                    idEmpleado = _context.Empleado
                        .Where(e => e.estado == 1 && e.idSucursal == sucursal!.id)
                        .OrderBy(e => e.id)
                        .Select(e => e.id)
                        .FirstOrDefault();
                }

                if (idEmpleado == 0)
                {
                    ModelState.AddModelError(string.Empty,
                        "No hay un vendedor activo en esa sucursal para registrar el pedido.");

                    return View(modelo);
                }

                var ahora = DateTime.Now;

                var venta = new Venta
                {
                    idCliente = cliente.id,
                    idEmpleado = idEmpleado,
                    idSucursal = sucursal!.id,
                    fechaVenta = ahora.Date,
                    tipoPago = modelo.TipoPago,
                    montoTotal = carrito.Total,
                    usuarioRegistro = UsuarioWeb,
                    fechaRegistro = ahora,
                    estado = 1
                };

                _context.Venta.Add(venta);
                _context.SaveChanges();

                foreach (var linea in carrito.Lineas)
                {
                    _context.VentaDetalle.Add(new VentaDetalle
                    {
                        idVenta = venta.id,
                        idPantalla = linea.Pantalla.id,
                        cantidad = linea.Cantidad,
                        precioUnitario = linea.Pantalla.precioVenta,
                        subtotal = linea.Subtotal,
                        usuarioRegistro = UsuarioWeb,
                        fechaRegistro = ahora,
                        estado = 1
                    });
                }

                _context.SaveChanges();
                transaccion.Commit();

                // A partir de acá el pedido está confirmado: el carrito se vacía.
                Carrito.Vaciar(HttpContext.Session);
                HttpContext.Session.SetString(ClaveUltimoPedido, venta.id.ToString());

                TempData["correoPedido"] = !string.IsNullOrWhiteSpace(modelo.Correo) &&
                                           _correo.Enviar(modelo.Correo!, $"Comprobante de compra #{venta.id} - OmniCell",
                                                          FacturaCorreoHtml.Generar(FacturaDeVenta(venta, cliente, sucursal!, carrito)))
                    ? modelo.Correo
                    : null;

                return RedirectToAction(nameof(Comprobante), new { id = venta.id });
            }
            catch (Exception ex)
            {
                // ROLLBACK: no queda ni la venta ni el descuento de stock.
                transaccion.Rollback();
                _logError(ex);
                ModelState.AddModelError(string.Empty,
                    "No se pudo registrar el pedido. Intenta otra vez en unos segundos.");
                return View(modelo);
            }
        }


        // --------------------------- COMPROBANTE -----------------------------

        // Comprobante del pedido recién confirmado (solo el de esta sesión).
        [HttpGet]
        public IActionResult Comprobante(int id)
        {
            string? guardado = HttpContext.Session.GetString(ClaveUltimoPedido);

            if (guardado != id.ToString())
                return RedirectToAction("Index", "Catalogo");

            var venta = _context.Venta.FirstOrDefault(x => x.id == id);

            if (venta == null)
                return RedirectToAction("Index", "Catalogo");

            var modelo = new ComprobanteViewModel
            {
                Venta = venta,
                Cliente = _context.Cliente.FirstOrDefault(x => x.id == venta.idCliente),
                Sucursal = _context.Sucursal.FirstOrDefault(x => x.id == venta.idSucursal),
                Empleado = _context.Empleado.FirstOrDefault(x => x.id == venta.idEmpleado),
                CorreoEnviado = TempData["correoPedido"] as string
            };

            modelo.Lineas = (from d in _context.VentaDetalle
                             join p in _context.Pantalla on d.idPantalla equals p.id
                             join c in _context.Calidad on p.idCalidad equals c.id
                             where d.idVenta == id && d.estado == 1
                             orderby d.id
                             select new ComprobanteLinea
                             {
                                 Sku = p.sku,
                                 Descripcion = p.descripcion,
                                 Calidad = c.nombre,
                                 Cantidad = d.cantidad,
                                 PrecioUnitario = d.precioUnitario
                             }).ToList();

            return View(modelo);
        }


        // ----------------------------- AUXILIARES ----------------------------

        // Cruza el carrito de la sesión con los productos activos de la base.
        private CarritoViewModel ArmarCarrito()
        {
            var lineas = Carrito.Leer(HttpContext.Session);
            var ids = lineas.Select(x => x.IdPantalla).ToList();

            var pantallas = _context.Pantalla
                .Include(x => x.Calidad)
                .Where(x => ids.Contains(x.id) && x.estado == 1)
                .ToDictionary(x => x.id);

            var modelo = new CarritoViewModel();

            foreach (var linea in lineas)
            {
                if (!pantallas.TryGetValue(linea.IdPantalla, out var pantalla))
                    continue;

                modelo.Lineas.Add(new CarritoLinea
                {
                    Pantalla = pantalla,
                    Cantidad = linea.Cantidad,
                    Imagen = Imagenes.RutaPantalla(_entorno, pantalla.sku, pantalla.Calidad?.nombre ?? string.Empty)
                });
            }

            return modelo;
        }

        // Sucursales activas que pueden entregar todo el carrito.
        private List<Sucursal> SucursalesConStock(List<CarritoLinea> lineas)
        {
            var ids = lineas.Select(x => x.Pantalla.id).ToList();

            var stock = _context.Inventario
                .Where(i => i.estado == 1 && ids.Contains(i.idPantalla))
                .Select(i => new { i.idSucursal, i.idPantalla, i.stockActual })
                .ToList();

            return _context.Sucursal
                .Where(s => s.estado == 1)
                .OrderBy(s => s.nombre)
                .ToList()
                .Where(s => lineas.All(l => stock.Any(i =>
                       i.idSucursal == s.id &&
                       i.idPantalla == l.Pantalla.id &&
                       i.stockActual >= l.Cantidad)))
                .ToList();
        }

        // Solo confirma si el CI/NIT ya existe. No devuelve datos personales: el nombre
        // va enmascarado y ni el teléfono ni la dirección se cargan en el formulario, así
        // nadie obtiene datos de terceros probando documentos. Al confirmar el pedido se
        // usan los datos guardados del cliente, no lo que se escriba acá.
        private void BuscarCliente(CheckoutViewModel modelo, string nitCi)
        {
            string documento = new string((nitCi ?? string.Empty).Where(char.IsDigit).ToArray());

            if (documento.Length == 0)
                return;

            modelo.BusquedaHecha = true;
            modelo.NitCi = documento;

            var cliente = _context.Cliente.FirstOrDefault(x => x.nitCi == documento && x.estado == 1);

            if (cliente == null)
                return;

            string nombre = string.IsNullOrWhiteSpace(cliente.razonSocial)
                ? (cliente.nombres + " " + cliente.primerApellido).Trim()
                : cliente.razonSocial;

            modelo.ClienteNombre = Enmascarar(nombre);
        }

        // Deja solo la inicial de cada palabra: "Rafael Perez" -> "R••• P•••".
        private static string Enmascarar(string? texto)
        {
            var partes = (texto ?? string.Empty)
                .Split(' ', StringSplitOptions.RemoveEmptyEntries)
                .Select(p => p.Substring(0, 1).ToUpper() + "•••");

            string resultado = string.Join(" ", partes);

            return resultado.Length == 0 ? "cliente registrado" : resultado;
        }

        private static string? Vacio(string? texto)
        {
            return string.IsNullOrWhiteSpace(texto) ? null : texto.Trim();
        }

        // La factura del pedido recién registrado, con los mismos datos que la de la
        // ficha de venta; el formato sale de Servicios/FacturaCorreoHtml.
        private static FacturaCorreo FacturaDeVenta(Venta venta, Cliente cliente,
                                                    Sucursal sucursal, CarritoViewModel carrito)
        {
            var factura = new FacturaCorreo
            {
                Id = venta.id,
                Fecha = venta.fechaRegistro,
                Cliente = string.IsNullOrWhiteSpace(cliente.razonSocial)
                    ? (cliente.nombres + " " + cliente.primerApellido).Trim()
                    : cliente.razonSocial,
                NitCi = cliente.nitCi,
                Sucursal = sucursal.nombre,
                TipoPago = venta.tipoPago,
                Total = carrito.Total
            };

            foreach (var linea in carrito.Lineas)
            {
                factura.Lineas.Add(new FacturaCorreoLinea
                {
                    Sku = linea.Pantalla.sku,
                    Descripcion = linea.Pantalla.descripcion,
                    Cantidad = linea.Cantidad,
                    PrecioUnitario = linea.Pantalla.precioVenta,
                    Subtotal = linea.Subtotal
                });
            }

            return factura;
        }

        private void _logError(Exception ex)
        {
            // Se registra sin datos personales del cliente.
            HttpContext.RequestServices
                .GetRequiredService<ILogger<CarritoController>>()
                .LogError(ex, "Error al registrar un pedido web");
        }

        // Solo se aceptan direcciones internas: evita que "volver" lleve a otro sitio.
        private IActionResult Volver(string? destino)
        {
            return Url.IsLocalUrl(destino)
                ? Redirect(destino!)
                : RedirectToAction("Index", "Catalogo");
        }
    }
}
