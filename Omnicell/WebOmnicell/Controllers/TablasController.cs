using System.Globalization;
using System.Net.Mail;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using WebOmnicell.Data;
using WebOmnicell.Models;
using WebOmnicell.Seguridad;
using WebOmnicell.Servicios;

namespace WebOmnicell.Controllers
{
    // Módulos de administración de las demás tablas.
    public class TablasController : Controller
    {
        private const int TamanoPagina = 13;

        // Las columnas de dinero y cantidad de la base son DECIMAL(10,2).
        private const decimal LimiteDecimal = 99999999.99m;

        private readonly LabOmnicellContext _context;
        private readonly CorreoServicio _correo;

        public TablasController(LabOmnicellContext context, CorreoServicio correo)
        {
            _context = context;
            _correo = correo;
        }

        // Los módulos se navegan desde el menú superior de la plantilla. Esta ruta
        // queda como entrada directa al listado de ventas para los enlaces antiguos.
        [HttpGet]
        public IActionResult Index()
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            return RedirectToAction(nameof(Ventas));
        }


        // ------------------------------- VENTAS -------------------------------

        [HttpGet]
        public IActionResult Ventas(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            parametro = (parametro ?? string.Empty).Trim();

            // SELECT con JOIN: venta + cliente + empleado + sucursal (solo activas).
            var consulta =
                from v in _context.Venta
                join c in _context.Cliente on v.idCliente equals c.id
                join e in _context.Empleado on v.idEmpleado equals e.id
                join s in _context.Sucursal on v.idSucursal equals s.id
                where v.estado == 1
                select new
                {
                    v.id,
                    v.fechaVenta,
                    Cliente = c.razonSocial ?? (c.nombres + " " + c.primerApellido),
                    v.tipoPago,
                    Vendedor = e.nombres + " " + e.primerApellido,
                    Sucursal = s.nombre,
                    v.montoTotal,
                    v.idSucursal
                };

            // El Vendedor solo ve las ventas de su propia sucursal.
            if (!Acceso.EsAdministrador(HttpContext.Session))
            {
                int? sucursal = SucursalDelUsuario();
                consulta = sucursal.HasValue
                    ? consulta.Where(x => x.idSucursal == sucursal.Value)
                    : consulta.Where(x => false);
            }

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.Cliente, patron) ||
                    EF.Functions.Like(x.Vendedor, patron) ||
                    EF.Functions.Like(x.Sucursal, patron));
            }

            // fechaVenta es DATE: dentro del mismo día el id fija el orden real.
            var pag = Paginar(consulta.OrderByDescending(x => x.fechaVenta)
                                      .ThenByDescending(x => x.id), pagina);

            return Lista("Ventas", "Ventas", parametro,
                new[] { "N.º", "Fecha", "Cliente", "Vendedor", "Sucursal", "Pago", "Total (Bs)" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.fechaVenta.ToString("dd/MM/yyyy"),
                    x.Cliente ?? "—",
                    x.Vendedor ?? "—",
                    x.Sucursal ?? "—",
                    x.tipoPago ?? "—",
                    x.montoTotal.ToString("N2")
                }).ToList(),
                pag,
                accionDetalle: "DetalleVenta",
                accionNuevo: "Venta",
                textoNuevo: "Nueva venta",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // --------------------------- NUEVA VENTA ------------------------------

        // Tipos de pago que acepta el panel (Venta.tipoPago es texto libre en la base).
        private static readonly string[] TiposPagoVenta = { "Efectivo", "QR", "Transferencia", "Tarjeta" };

        // Cliente genérico con el que se registra la venta cuando no se elige uno.
        private const string TipoClienteContado = "Consumidor Final";

        // Formulario para registrar una venta desde el panel, igual que FrmVentas:
        // el vendedor y la sucursal salen de la sesión.
        [HttpGet]
        public IActionResult Venta()
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            var empleado = EmpleadoDeSesion();

            if (empleado == null)
            {
                TempData["error"] = "Tu usuario no tiene un empleado asignado; no se puede registrar la venta.";
                return RedirectToAction(nameof(Ventas));
            }

            return View(PrepararVenta(new VentaFormViewModel(), empleado));
        }

        // Guarda la venta y descuenta el stock, igual que VentaCln.registrarVenta.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarVenta(VentaFormViewModel datos)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            var empleado = EmpleadoDeSesion();

            if (empleado == null)
            {
                TempData["error"] = "Tu usuario no tiene un empleado asignado; no se puede registrar la venta.";
                return RedirectToAction(nameof(Ventas));
            }

            var modelo = datos;

            modelo.Lineas = (modelo.Lineas ?? new List<VentaLineaForm>())
                .Where(x => x.IdPantalla > 0 && x.Cantidad > 0)
                .ToList();

            // El cliente no es obligatorio: sin cliente la venta se registra a nombre de
            // "Consumidor Final", que ya existe en la base (CI/NIT 0).
            Cliente? cliente = null;

            if (modelo.IdCliente.HasValue)
            {
                cliente = _context.Cliente
                    .FirstOrDefault(x => x.id == modelo.IdCliente.Value && x.estado == 1);

                if (cliente == null)
                    ModelState.AddModelError(nameof(modelo.IdCliente), "El cliente elegido ya no está disponible.");
            }
            else
            {
                cliente = _context.Cliente
                    .Where(x => x.estado == 1 && x.tipoCliente == TipoClienteContado)
                    .OrderBy(x => x.id)
                    .FirstOrDefault();

                if (cliente == null)
                    ModelState.AddModelError(nameof(modelo.IdCliente),
                        "No existe el cliente «" + TipoClienteContado + "». Elige un cliente o regístralo.");
            }

            if (string.IsNullOrWhiteSpace(modelo.TipoPago) || !TiposPagoVenta.Contains(modelo.TipoPago))
                ModelState.AddModelError(nameof(modelo.TipoPago), "Seleccione un tipo de pago.");

            if (modelo.Lineas.Count == 0)
                ModelState.AddModelError(string.Empty, "Agregue al menos un producto a la venta.");

            var ids = modelo.Lineas.Select(x => x.IdPantalla).Distinct().ToList();

            var productos = _context.Pantalla
                .Where(x => ids.Contains(x.id) && x.estado == 1)
                .Select(x => new { x.id, x.sku, x.precioVenta })
                .ToList()
                .ToDictionary(x => x.id);

            var inventario = _context.Inventario
                .Where(x => x.idSucursal == empleado.idSucursal &&
                            ids.Contains(x.idPantalla) && x.estado == 1)
                .ToList()
                .ToDictionary(x => x.idPantalla);

            // Las líneas se arman una sola vez, agrupadas por pantalla: con ellas se
            // valida, se calcula el total y se guardan los detalles.
            var lineas = modelo.Lineas
                .GroupBy(x => x.IdPantalla)
                .Select(grupo =>
                {
                    productos.TryGetValue(grupo.Key, out var producto);
                    inventario.TryGetValue(grupo.Key, out var fila);

                    decimal cantidad = grupo.Sum(x => x.Cantidad);
                    decimal precio = producto?.precioVenta ?? 0;

                    // Si un factor está fuera del rango de la columna se marca el importe
                    // como inválido en vez de multiplicar (evita desbordar el decimal).
                    decimal subtotal = cantidad > LimiteDecimal || precio > LimiteDecimal
                        ? -1
                        : Math.Round(cantidad * precio, 2);

                    return new
                    {
                        id = grupo.Key,
                        cantidad,
                        precio,
                        subtotal,
                        producto,
                        fila
                    };
                })
                .ToList();

            foreach (var linea in lineas)
            {
                if (linea.producto == null)
                {
                    ModelState.AddModelError(string.Empty, "Uno de los productos ya no está disponible.");
                    continue;
                }

                if (linea.precio <= 0)
                {
                    ModelState.AddModelError(string.Empty,
                        "El producto " + linea.producto.sku + " no tiene precio de venta configurado.");
                }

                // Un subtotal que redondea a cero rompe la restricción subtotal > 0.
                if (linea.subtotal <= 0 || linea.subtotal > LimiteDecimal)
                {
                    ModelState.AddModelError(string.Empty,
                        "La cantidad de " + linea.producto.sku + " no genera un importe válido.");
                }

                // La misma pantalla no puede superar el stock de la sucursal.
                if (linea.fila == null || linea.fila.stockActual < linea.cantidad)
                {
                    ModelState.AddModelError(string.Empty,
                        "No hay stock suficiente de " + linea.producto.sku + " en esta sucursal.");
                }
            }

            if (lineas.Sum(x => x.subtotal) > LimiteDecimal)
                ModelState.AddModelError(string.Empty, "El total de la venta excede el máximo permitido.");

            if (!ModelState.IsValid)
                return View("Venta", PrepararVenta(modelo, empleado));

            string usuario = HttpContext.Session.GetString("usuario") ?? string.Empty;
            var ahora = DateTime.Now;

            // Venta, líneas y descuento de stock: se confirman juntos o no se guarda nada.
            using var transaccion = _context.Database.BeginTransaction();

            try
            {
                var venta = new Venta
                {
                    idCliente = cliente!.id,
                    idEmpleado = empleado.id,
                    idSucursal = empleado.idSucursal,
                    // fechaVenta es DATE: se manda ya recortada, sin depender del recorte de SQL Server.
                    fechaVenta = ahora.Date,
                    tipoPago = modelo.TipoPago,
                    montoTotal = lineas.Sum(x => x.subtotal),
                    usuarioRegistro = usuario,
                    fechaRegistro = ahora,
                    estado = 1
                };

                _context.Venta.Add(venta);
                _context.SaveChanges();

                foreach (var linea in lineas)
                {
                    // El stock se descuenta en la sucursal del vendedor.
                    linea.fila!.stockActual -= linea.cantidad;

                    _context.VentaDetalle.Add(new VentaDetalle
                    {
                        idVenta = venta.id,
                        idPantalla = linea.id,
                        cantidad = linea.cantidad,
                        precioUnitario = linea.precio,
                        subtotal = linea.subtotal,
                        usuarioRegistro = usuario,
                        fechaRegistro = ahora,
                        estado = 1
                    });
                }

                _context.SaveChanges();
                transaccion.Commit();

                TempData["ok"] = "Venta N.º " + venta.id + " registrada correctamente.";
                return RedirectToAction(nameof(DetalleVenta), new { id = venta.id });
            }
            catch
            {
                transaccion.Rollback();
                throw;
            }
        }

        // Completa las listas del formulario de venta para la sucursal del empleado.
        private VentaFormViewModel PrepararVenta(VentaFormViewModel modelo, Empleado empleado)
        {
            modelo.Empleado = (empleado.nombres + " " + empleado.primerApellido).Trim();

            modelo.Sucursal = _context.Sucursal
                .Where(x => x.id == empleado.idSucursal)
                .Select(x => x.nombre)
                .FirstOrDefault() ?? string.Empty;

            modelo.Clientes = _context.Cliente
                .Where(x => x.estado == 1)
                .OrderBy(x => x.razonSocial ?? x.nombres)
                .ToList();

            modelo.TiposPago = TiposPagoVenta.ToList();

            // Solo lo que tiene fila de inventario en esa sucursal, con su stock real.
            modelo.Productos = (from i in _context.Inventario
                                join p in _context.Pantalla on i.idPantalla equals p.id
                                join c in _context.Calidad on p.idCalidad equals c.id
                                where i.estado == 1 && p.estado == 1 && i.idSucursal == empleado.idSucursal
                                orderby p.descripcion
                                select new ProductoDocumento
                                {
                                    Id = p.id,
                                    Sku = p.sku,
                                    Descripcion = p.descripcion,
                                    Calidad = c.nombre,
                                    Precio = p.precioVenta,
                                    Stock = i.stockActual
                                }).ToList();

            return modelo;
        }

        // Empleado de la sesión: de ahí salen la sucursal y el vendedor del documento.
        private Empleado? EmpleadoDeSesion()
        {
            if (!int.TryParse(HttpContext.Session.GetString("idEmpleado"), out int idEmpleado))
                return null;

            return _context.Empleado.FirstOrDefault(x => x.id == idEmpleado && x.estado == 1);
        }


        // ------------------------------ CLIENTES ------------------------------

        [HttpGet]
        public IActionResult Clientes(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta = _context.Cliente
                .Where(x => x.estado == 1)
                .Select(x => new
                {
                    x.id,
                    x.nitCi,
                    Nombre = x.razonSocial ?? (x.nombres + " " + x.primerApellido),
                    x.telefono,
                    x.tipoCliente
                });

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.Nombre, patron) ||
                    EF.Functions.Like(x.nitCi, patron) ||
                    EF.Functions.Like(x.telefono, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.Nombre), pagina);

            return Lista("Clientes", "Clientes", parametro,
                new[] { "N.º", "Cliente", "CI / NIT", "Teléfono", "Tipo" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.Nombre ?? "—",
                    x.nitCi ?? "—",
                    x.telefono ?? "—",
                    x.tipoCliente ?? "—"
                }).ToList(),
                pag,
                accionEditar: "Cliente",
                textoNuevo: "Nuevo cliente",
                accionEliminar: "EliminarCliente",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // ------------------------------ COMPRAS -------------------------------

        [HttpGet]
        public IActionResult Compras(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            // SELECT con JOIN: compra + proveedor + empleado (solo activas).
            var consulta =
                from c in _context.Compra
                join p in _context.Proveedor on c.idProveedor equals p.id
                join e in _context.Empleado on c.idEmpleado equals e.id
                where c.estado == 1
                select new
                {
                    c.id,
                    c.fechaCompra,
                    Proveedor = p.razonSocial,
                    Empleado = e.nombres + " " + e.primerApellido,
                    c.factura,
                    c.costoTotal
                };

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.Proveedor, patron) ||
                    EF.Functions.Like(x.factura, patron));
            }

            // fechaCompra es DATE: dentro del mismo día el id fija el orden real.
            var pag = Paginar(consulta.OrderByDescending(x => x.fechaCompra)
                                      .ThenByDescending(x => x.id), pagina);

            return Lista("Compras", "Compras", parametro,
                new[] { "N.º", "Fecha", "Proveedor", "Empleado", "Factura", "Costo (Bs)" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.fechaCompra.ToString("dd/MM/yyyy"),
                    x.Proveedor ?? "—",
                    x.Empleado ?? "—",
                    x.factura ?? "—",
                    x.costoTotal.ToString("N2")
                }).ToList(),
                pag,
                accionDetalle: "DetalleCompra",
                accionNuevo: "Compra",
                textoNuevo: "Nueva compra",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // --------------------------- NUEVA COMPRA -----------------------------

        // Formulario para registrar una compra desde el panel, igual que FrmCompras:
        // el empleado y la sucursal destino salen de la sesión.
        [HttpGet]
        public IActionResult Compra()
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var empleado = EmpleadoDeSesion();

            if (empleado == null)
            {
                TempData["error"] = "Tu usuario no tiene un empleado asignado; no se puede registrar la compra.";
                return RedirectToAction(nameof(Compras));
            }

            return View(PrepararCompra(new CompraFormViewModel(), empleado));
        }

        // Guarda la compra con sus líneas y suma las unidades al inventario, igual
        // que CompraCln.registrarCompra en el escritorio.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarCompra(CompraFormViewModel datos)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var empleado = EmpleadoDeSesion();

            if (empleado == null)
            {
                TempData["error"] = "Tu usuario no tiene un empleado asignado; no se puede registrar la compra.";
                return RedirectToAction(nameof(Compras));
            }

            var modelo = datos;

            modelo.Factura = (modelo.Factura ?? string.Empty).Trim();

            modelo.Lineas = (modelo.Lineas ?? new List<CompraLineaForm>())
                .Where(x => x.IdPantalla > 0 && x.Cantidad > 0)
                .ToList();

            if (!modelo.IdProveedor.HasValue ||
                !_context.Proveedor.Any(x => x.id == modelo.IdProveedor.Value && x.estado == 1))
            {
                ModelState.AddModelError(nameof(modelo.IdProveedor), "Seleccione un proveedor.");
            }

            if (modelo.Factura.Length == 0)
                ModelState.AddModelError(nameof(modelo.Factura), "Ingrese el número de factura.");
            else if (modelo.Factura.Length > 30)
                ModelState.AddModelError(nameof(modelo.Factura), "La factura admite hasta 30 caracteres.");

            if (modelo.Lineas.Count == 0)
                ModelState.AddModelError(string.Empty, "Agregue al menos un producto a la compra.");

            if (modelo.Lineas.Any(x => x.CostoUnitario <= 0))
                ModelState.AddModelError(string.Empty, "El costo unitario debe ser mayor a cero.");

            var idsProducto = modelo.Lineas.Select(x => x.IdPantalla).Distinct().ToList();

            var productos = _context.Pantalla
                .Where(x => idsProducto.Contains(x.id) && x.estado == 1)
                .Select(x => new { x.id })
                .ToList();

            if (modelo.Lineas.Any(x => !productos.Any(p => p.id == x.IdPantalla)))
                ModelState.AddModelError(string.Empty, "Uno de los productos ya no está disponible.");

            // Igual que en la venta, las líneas se arman antes de validar y de insertar,
            // así el total ya está calculado cuando se guarda la cabecera.
            var lineas = modelo.Lineas
                .Select(linea => new
                {
                    linea.IdPantalla,
                    linea.Cantidad,
                    linea.CostoUnitario,

                    // Idem venta: fuera de rango el importe queda inválido, no se multiplica.
                    subtotal = linea.Cantidad > LimiteDecimal || linea.CostoUnitario > LimiteDecimal
                        ? -1
                        : Math.Round(linea.Cantidad * linea.CostoUnitario, 2)
                })
                .ToList();

            // Cantidad y dinero son DECIMAL(10,2) en la base: fuera de rango, o con un
            // subtotal que redondea a cero, el guardado falla en SQL Server.
            if (lineas.Any(x => x.subtotal <= 0 || x.subtotal > LimiteDecimal))
                ModelState.AddModelError(string.Empty,
                    "Revisá la cantidad y el costo unitario: el importe de la línea no es válido.");

            if (lineas.Sum(x => x.subtotal) > LimiteDecimal)
                ModelState.AddModelError(string.Empty, "El costo total de la compra excede el máximo permitido.");

            if (!ModelState.IsValid)
                return View("Compra", PrepararCompra(modelo, empleado));

            string usuario = HttpContext.Session.GetString("usuario") ?? string.Empty;
            var ahora = DateTime.Now;

            // Compra, líneas e ingreso al inventario: se confirman juntos o nada.
            using var transaccion = _context.Database.BeginTransaction();

            try
            {
                var compra = new Compra
                {
                    idProveedor = modelo.IdProveedor!.Value,
                    idEmpleado = empleado.id,
                    // fechaCompra es DATE: se manda ya recortada, sin depender del recorte de SQL Server.
                    fechaCompra = ahora.Date,
                    factura = modelo.Factura,
                    costoTotal = lineas.Sum(x => x.subtotal),
                    usuarioRegistro = usuario,
                    fechaRegistro = ahora,
                    estado = 1
                };

                _context.Compra.Add(compra);
                _context.SaveChanges();

                foreach (var linea in lineas)
                {
                    _context.CompraDetalle.Add(new CompraDetalle
                    {
                        idCompra = compra.id,
                        idPantalla = linea.IdPantalla,
                        cantidad = linea.Cantidad,
                        costoUnitario = linea.CostoUnitario,
                        subtotal = linea.subtotal,
                        usuarioRegistro = usuario,
                        fechaRegistro = ahora,
                        estado = 1
                    });
                }

                // Las unidades entran al inventario de la sucursal del empleado.
                var cantidades = lineas
                    .GroupBy(x => x.IdPantalla)
                    .Select(g => new { idPantalla = g.Key, cantidad = g.Sum(x => x.Cantidad) })
                    .ToList();

                foreach (var cantidad in cantidades)
                {
                    var inventario = _context.Inventario.FirstOrDefault(x =>
                        x.idSucursal == empleado.idSucursal && x.idPantalla == cantidad.idPantalla);

                    if (inventario == null)
                    {
                        _context.Inventario.Add(new Inventario
                        {
                            idSucursal = empleado.idSucursal,
                            idPantalla = cantidad.idPantalla,
                            stockActual = cantidad.cantidad,
                            stockMinimo = 0,
                            usuarioRegistro = usuario,
                            fechaRegistro = ahora,
                            estado = 1
                        });
                    }
                    else
                    {
                        inventario.stockActual += cantidad.cantidad;
                        inventario.estado = 1;
                    }
                }

                _context.SaveChanges();
                transaccion.Commit();

                TempData["ok"] = "Compra N.º " + compra.id + " registrada correctamente.";
                return RedirectToAction(nameof(DetalleCompra), new { id = compra.id });
            }
            catch
            {
                transaccion.Rollback();
                throw;
            }
        }

        // Completa las listas del formulario de compra.
        private CompraFormViewModel PrepararCompra(CompraFormViewModel modelo, Empleado empleado)
        {
            modelo.Empleado = (empleado.nombres + " " + empleado.primerApellido).Trim();

            modelo.Sucursal = _context.Sucursal
                .Where(x => x.id == empleado.idSucursal)
                .Select(x => x.nombre)
                .FirstOrDefault() ?? string.Empty;

            modelo.Proveedores = _context.Proveedor
                .Where(x => x.estado == 1)
                .OrderBy(x => x.razonSocial)
                .ToList();

            modelo.Productos = (from p in _context.Pantalla
                                join c in _context.Calidad on p.idCalidad equals c.id
                                where p.estado == 1
                                orderby p.descripcion
                                select new ProductoDocumento
                                {
                                    Id = p.id,
                                    Sku = p.sku,
                                    Descripcion = p.descripcion,
                                    Calidad = c.nombre,
                                    Precio = p.precioVenta,
                                    Stock = p.stockTotal
                                }).ToList();

            return modelo;
        }


        // ------------------------ DETALLE DE UNA VENTA ------------------------

        // Encabezado y líneas de la venta, igual que FrmDetalleVenta del escritorio.
        // El Vendedor solo puede abrir las ventas de su propia sucursal.
        [HttpGet]
        // Con parcial=true devuelve solo la ficha, para abrirla en la ventana del listado.
        public IActionResult DetalleVenta(int id, bool parcial = false)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            var venta = CargarVenta(id);

            if (venta == null) return NotFound();

            var compatibles = Compatibilidades();

            var modelo = new DetalleDocumentoViewModel
            {
                Id = venta.Id,
                PermiteCorreo = true,
                Titulo = "Detalle de la venta",
                Subtitulo = "Venta N.º " + venta.Id.ToString(),
                AccionVolver = "Ventas",
                TextoTotal = "Total de la venta",
                Total = venta.MontoTotal.ToString("N2") + " Bs",
                Columnas = new[]
                {
                    "SKU", "Marca", "Modelo", "Descripción", "Calidad",
                    "Cantidad", "Precio (Bs)", "Subtotal (Bs)", "Garantía"
                },
                Datos = new List<DatoDetalle>
                {
                    new DatoDetalle { Etiqueta = "N.º", Valor = venta.Id.ToString() },
                    new DatoDetalle { Etiqueta = "Fecha", Valor = venta.FechaVenta.ToString("dd/MM/yyyy") },
                    new DatoDetalle { Etiqueta = "Cliente", Valor = venta.Cliente ?? "—" },
                    new DatoDetalle { Etiqueta = "CI / NIT", Valor = venta.NitCi ?? "—" },
                    new DatoDetalle { Etiqueta = "Vendedor", Valor = venta.Vendedor ?? "—" },
                    new DatoDetalle { Etiqueta = "Sucursal", Valor = venta.Sucursal ?? "—" },
                    new DatoDetalle { Etiqueta = "Tipo de pago", Valor = venta.TipoPago ?? "—" }
                }
            };

            foreach (var linea in venta.Lineas)
            {
                string marca = "—";
                string modeloPantalla = "—";

                if (compatibles.TryGetValue(linea.IdPantalla, out var compatible))
                {
                    marca = compatible.Marca;
                    modeloPantalla = compatible.Modelo;
                }

                modelo.Filas.Add(new[]
                {
                    linea.Sku,
                    marca,
                    modeloPantalla,
                    linea.Descripcion,
                    linea.Calidad,
                    linea.Cantidad.ToString("0.##"),
                    linea.PrecioUnitario.ToString("N2"),
                    linea.Subtotal.ToString("N2"),
                    string.IsNullOrWhiteSpace(linea.Garantia) ? "—" : linea.Garantia
                });
            }

            return parcial ? PartialView("_Detalle", modelo) : View("Detalle", modelo);
        }


        // ----------------------- DETALLE DE UNA COMPRA ------------------------

        // Encabezado y líneas de la compra, igual que FrmDetalleCompra del escritorio.
        [HttpGet]
        // Con parcial=true devuelve solo la ficha, para abrirla en la ventana del listado.
        public IActionResult DetalleCompra(int id, bool parcial = false)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var cabecera = (from c in _context.Compra
                            join p in _context.Proveedor on c.idProveedor equals p.id
                            join e in _context.Empleado on c.idEmpleado equals e.id
                            where c.id == id && c.estado == 1
                            select new
                            {
                                c.id,
                                c.fechaCompra,
                                c.factura,
                                c.costoTotal,
                                Proveedor = p.razonSocial,
                                p.pais,
                                p.contactoPersona,
                                p.telefono,
                                Empleado = e.nombres + " " + e.primerApellido
                            }).FirstOrDefault();

            if (cabecera == null) return NotFound();

            var compatibles = Compatibilidades();

            var lineas = (from d in _context.CompraDetalle
                          join p in _context.Pantalla on d.idPantalla equals p.id
                          join c in _context.Calidad on p.idCalidad equals c.id
                          where d.idCompra == id && d.estado == 1
                          orderby d.id
                          select new
                          {
                              p.sku,
                              p.descripcion,
                              calidad = c.nombre,
                              d.idPantalla,
                              d.cantidad,
                              d.costoUnitario,
                              d.subtotal
                          }).ToList();

            var modelo = new DetalleDocumentoViewModel
            {
                Id = cabecera.id,
                Titulo = "Detalle de la compra",
                Subtitulo = "Compra N.º " + cabecera.id.ToString(),
                AccionVolver = "Compras",
                TextoTotal = "Costo total de la compra",
                Total = cabecera.costoTotal.ToString("N2") + " Bs",
                Columnas = new[]
                {
                    "SKU", "Marca", "Modelo", "Descripción", "Calidad",
                    "Cantidad", "Costo unitario (Bs)", "Subtotal (Bs)"
                },
                Datos = new List<DatoDetalle>
                {
                    new DatoDetalle { Etiqueta = "N.º", Valor = cabecera.id.ToString() },
                    new DatoDetalle { Etiqueta = "Fecha", Valor = cabecera.fechaCompra.ToString("dd/MM/yyyy") },
                    new DatoDetalle { Etiqueta = "Factura", Valor = cabecera.factura ?? "—" },
                    new DatoDetalle { Etiqueta = "Proveedor", Valor = cabecera.Proveedor ?? "—" },
                    new DatoDetalle { Etiqueta = "País", Valor = cabecera.pais ?? "—" },
                    new DatoDetalle { Etiqueta = "Contacto", Valor = cabecera.contactoPersona ?? "—" },
                    new DatoDetalle { Etiqueta = "Teléfono", Valor = cabecera.telefono ?? "—" },
                    new DatoDetalle { Etiqueta = "Empleado", Valor = cabecera.Empleado ?? "—" }
                }
            };

            foreach (var linea in lineas)
            {
                string marca = "—";
                string modeloPantalla = "—";

                if (compatibles.TryGetValue(linea.idPantalla, out var compatible))
                {
                    marca = compatible.Marca;
                    modeloPantalla = compatible.Modelo;
                }

                modelo.Filas.Add(new[]
                {
                    linea.sku,
                    marca,
                    modeloPantalla,
                    linea.descripcion,
                    linea.calidad,
                    linea.cantidad.ToString("0.##"),
                    linea.costoUnitario.ToString("N2"),
                    linea.subtotal.ToString("N2")
                });
            }

            return parcial ? PartialView("_Detalle", modelo) : View("Detalle", modelo);
        }


        // -------------------- FACTURA POR CORREO (VENTAS) ---------------------

        // Envía la factura de una venta al correo escrito en la ficha.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EnviarFactura(int id, string? correo)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            correo = (correo ?? string.Empty).Trim();

            if (!MailAddress.TryCreate(correo, out _))
            {
                TempData["error"] = "Escribe un correo válido para enviar la factura.";
                return RedirectToAction(nameof(DetalleVenta), new { id });
            }

            var venta = CargarVenta(id);

            if (venta == null) return NotFound();

            if (!_correo.Habilitado)
            {
                TempData["error"] =
                    "El correo no está configurado. Completa la sección \"Correo\" de appsettings.json y reinicia el sitio.";

                return RedirectToAction(nameof(DetalleVenta), new { id });
            }

            bool enviado = _correo.Enviar(correo, "Factura de la venta N.º " + id + " - OmniCell",
                                          FacturaCorreoHtml.Generar(venta.Factura()));

            TempData[enviado ? "ok" : "error"] = enviado
                ? "Factura enviada a " + correo + "."
                : "No se pudo enviar el correo. Revisa los datos del servidor SMTP.";

            return RedirectToAction(nameof(DetalleVenta), new { id });
        }

        // Lee una venta con sus líneas una sola vez: la usan la ficha del detalle y
        // la factura del correo. Devuelve null si no existe o si el Vendedor pide
        // una venta de otra sucursal.
        private VentaDetallada? CargarVenta(int id)
        {
            var cabecera = (from v in _context.Venta
                            join c in _context.Cliente on v.idCliente equals c.id
                            join e in _context.Empleado on v.idEmpleado equals e.id
                            join s in _context.Sucursal on v.idSucursal equals s.id
                            where v.id == id && v.estado == 1
                            select new
                            {
                                v.id,
                                v.fechaVenta,
                                v.tipoPago,
                                v.montoTotal,
                                v.idSucursal,
                                Cliente = c.razonSocial ?? (c.nombres + " " + c.primerApellido),
                                c.nitCi,
                                Vendedor = e.nombres + " " + e.primerApellido,
                                Sucursal = s.nombre
                            }).FirstOrDefault();

            if (cabecera == null) return null;

            // El Vendedor solo ve (y manda) las ventas de su sucursal.
            if (!Acceso.EsAdministrador(HttpContext.Session) &&
                SucursalDelUsuario() != cabecera.idSucursal)
                return null;

            var lineas = (from d in _context.VentaDetalle
                          join p in _context.Pantalla on d.idPantalla equals p.id
                          join c in _context.Calidad on p.idCalidad equals c.id
                          where d.idVenta == id && d.estado == 1
                          orderby d.id
                          select new
                          {
                              p.sku,
                              p.descripcion,
                              calidad = c.nombre,
                              d.idPantalla,
                              d.cantidad,
                              d.precioUnitario,
                              d.subtotal,
                              d.observacionGarantia
                          }).ToList();

            var venta = new VentaDetallada
            {
                Id = cabecera.id,
                FechaVenta = cabecera.fechaVenta,
                TipoPago = cabecera.tipoPago,
                MontoTotal = cabecera.montoTotal,
                Cliente = cabecera.Cliente,
                NitCi = cabecera.nitCi,
                Vendedor = cabecera.Vendedor,
                Sucursal = cabecera.Sucursal
            };

            foreach (var linea in lineas)
            {
                venta.Lineas.Add(new LineaVenta
                {
                    Sku = linea.sku,
                    Descripcion = linea.descripcion,
                    Calidad = linea.calidad,
                    IdPantalla = linea.idPantalla,
                    Cantidad = linea.cantidad,
                    PrecioUnitario = linea.precioUnitario,
                    Subtotal = linea.subtotal,
                    Garantia = linea.observacionGarantia
                });
            }

            return venta;
        }

        // Venta con sus líneas: lo que necesitan la ficha y la factura del correo.
        private sealed class VentaDetallada
        {
            public int Id { get; set; }
            public DateTime FechaVenta { get; set; }
            public string? TipoPago { get; set; }
            public decimal MontoTotal { get; set; }
            public string? Cliente { get; set; }
            public string? NitCi { get; set; }
            public string? Vendedor { get; set; }
            public string? Sucursal { get; set; }
            public List<LineaVenta> Lineas { get; set; } = new List<LineaVenta>();

            // Los mismos datos con la forma que espera el HTML de la factura.
            public FacturaCorreo Factura()
            {
                var factura = new FacturaCorreo
                {
                    Id = Id,
                    Fecha = FechaVenta,
                    Cliente = Cliente,
                    NitCi = NitCi,
                    Sucursal = Sucursal,
                    TipoPago = TipoPago,
                    Total = MontoTotal
                };

                foreach (var linea in Lineas)
                {
                    factura.Lineas.Add(new FacturaCorreoLinea
                    {
                        Sku = linea.Sku,
                        Descripcion = linea.Descripcion,
                        Cantidad = linea.Cantidad,
                        PrecioUnitario = linea.PrecioUnitario,
                        Subtotal = linea.Subtotal
                    });
                }

                return factura;
            }
        }

        private sealed class LineaVenta
        {
            public string Sku { get; set; } = string.Empty;
            public string Descripcion { get; set; } = string.Empty;
            public string Calidad { get; set; } = string.Empty;
            public string? Garantia { get; set; }
            public int IdPantalla { get; set; }
            public decimal Cantidad { get; set; }
            public decimal PrecioUnitario { get; set; }
            public decimal Subtotal { get; set; }
        }

        // Marca y modelo de cada pantalla según Compatibilidad (la primera vigente).
        private Dictionary<int, (string Marca, string Modelo)> Compatibilidades()
        {
            return (from c in _context.Compatibilidad
                    join m in _context.Modelo on c.idModelo equals m.id
                    join ma in _context.Marca on m.idMarca equals ma.id
                    where c.estado == 1
                    select new { c.idPantalla, Marca = ma.nombre, Modelo = m.nombre })
                .ToList()
                .GroupBy(x => x.idPantalla)
                .ToDictionary(g => g.Key, g => (g.First().Marca, g.First().Modelo));
        }


        // ---------------------------- PROVEEDORES -----------------------------

        [HttpGet]
        public IActionResult Proveedores(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta = _context.Proveedor
                .Where(x => x.estado == 1)
                .Select(x => new { x.id, x.razonSocial, x.pais, x.contactoPersona, x.telefono });

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.razonSocial, patron) ||
                    EF.Functions.Like(x.pais, patron) ||
                    EF.Functions.Like(x.contactoPersona, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.razonSocial), pagina);

            return Lista("Proveedores", "Proveedores", parametro,
                new[] { "N.º", "Razón social", "País", "Contacto", "Teléfono" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.razonSocial,
                    x.pais ?? "—",
                    x.contactoPersona ?? "—",
                    x.telefono ?? "—"
                }).ToList(),
                pag,
                accionEditar: "Proveedor",
                textoNuevo: "Nuevo proveedor",
                accionEliminar: "EliminarProveedor",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // ----------------------------- EMPLEADOS ------------------------------

        [HttpGet]
        public IActionResult Empleados(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta =
                from e in _context.Empleado
                join s in _context.Sucursal on e.idSucursal equals s.id
                where e.estado == 1
                select new
                {
                    e.id,
                    Nombre = e.nombres + " " + e.primerApellido,
                    e.ci,
                    e.celular,
                    e.cargo,
                    Sucursal = s.nombre
                };

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.Nombre, patron) ||
                    EF.Functions.Like(x.ci, patron) ||
                    EF.Functions.Like(x.cargo, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.Nombre), pagina);

            return Lista("Empleados", "Empleados", parametro,
                new[] { "N.º", "Empleado", "CI", "Celular", "Cargo", "Sucursal" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.Nombre,
                    x.ci ?? "—",
                    x.celular.HasValue ? x.celular.Value.ToString() : "—",
                    x.cargo ?? "—",
                    x.Sucursal
                }).ToList(),
                pag,
                accionEditar: "Empleado",
                textoNuevo: "Nuevo empleado",
                accionEliminar: "EliminarEmpleado",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // ------------------------------ USUARIOS ------------------------------

        [HttpGet]
        public IActionResult Usuarios(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta =
                from u in _context.Usuario
                join r in _context.Rol on u.idRol equals r.id
                join e in _context.Empleado on u.idEmpleado equals e.id into empleados
                from e in empleados.DefaultIfEmpty()
                where u.estado == 1
                select new
                {
                    u.id,
                    u.nombreUsuario,
                    Rol = r.nombre,
                    Empleado = e == null ? "—" : e.nombres + " " + e.primerApellido,
                    Estado = u.estado == 1 ? "Activo" : "Inactivo"
                };

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.nombreUsuario, patron) ||
                    EF.Functions.Like(x.Rol, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.nombreUsuario), pagina);

            return Lista("Usuarios", "Usuarios", parametro,
                new[] { "N.º", "Usuario", "Rol", "Empleado", "Estado" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.nombreUsuario,
                    x.Rol,
                    x.Empleado,
                    x.Estado
                }).ToList(),
                pag,
                anchos: new[] { "44px", "", "", "", "90px" },
                accionEditar: "Usuario",
                textoNuevo: "Nuevo usuario",
                accionEliminar: "EliminarUsuario",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // ------------------------------ PANTALLAS -----------------------------

        [HttpGet]
        public IActionResult Pantallas(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta = from p in _context.Pantalla
                           join c in _context.Calidad on p.idCalidad equals c.id
                           where p.estado == 1
                           select new
                           {
                               p.id,
                               p.sku,
                               p.descripcion,
                               calidad = c.nombre,
                               tecnologia = p.Tecnologia != null ? p.Tecnologia.nombre : "—",
                               p.precioVenta,
                               p.stockTotal
                           };

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.sku, patron) ||
                    EF.Functions.Like(x.descripcion, patron) ||
                    EF.Functions.Like(x.calidad, patron) ||
                    EF.Functions.Like(x.tecnologia, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.descripcion), pagina);

            return Lista("Pantallas", "Pantallas", parametro,
                new[] { "N.º", "SKU", "Descripción", "Calidad", "Tecnología", "Precio (Bs)", "Stock" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.sku,
                    x.descripcion,
                    x.calidad,
                    x.tecnologia,
                    x.precioVenta.ToString("N2"),
                    x.stockTotal.ToString("N0")
                }).ToList(),
                pag,
                accionEditar: "Pantalla",
                textoNuevo: "Nueva pantalla",
                accionEliminar: "EliminarPantalla",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // ----------------------------- INVENTARIO -----------------------------

        [HttpGet]
        public IActionResult Inventario(string parametro, bool soloBajo = false, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            // Regla de stock bajo: stock en o por debajo del mínimo.
            int enAlerta = _context.Inventario
                .Count(i => i.estado == 1 && i.stockActual <= i.stockMinimo);

            var filasInventario = _context.Inventario.Where(i => i.estado == 1);

            if (soloBajo)
                filasInventario = filasInventario.Where(i => i.stockActual <= i.stockMinimo);

            var consulta =
                from i in filasInventario
                join s in _context.Sucursal on i.idSucursal equals s.id
                join p in _context.Pantalla on i.idPantalla equals p.id
                select new
                {
                    i.id,
                    Sucursal = s.nombre,
                    p.sku,
                    Descripcion = p.descripcion,
                    i.stockActual,
                    i.stockMinimo
                };

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.Sucursal, patron) ||
                    EF.Functions.Like(x.sku, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.Sucursal).ThenBy(x => x.sku), pagina);

            return Lista("Inventario", "Inventario", parametro,
                new[] { "N.º", "Sucursal", "SKU", "Pantalla", "Stock", "Mínimo" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.Sucursal,
                    x.sku,
                    x.Descripcion,
                    x.stockActual.ToString("N0"),
                    x.stockMinimo.ToString("N0")
                }).ToList(),
                pag,
                accionEditar: "InventarioMinimo",
                ids: pag.datos.Select(x => x.id).ToList(),
                alertas: pag.datos.Select(x => x.stockActual <= x.stockMinimo).ToList(),
                columnaAlerta: 4,
                filtroTexto: "Solo stock bajo",
                filtroActivo: soloBajo,
                filtroTotal: enAlerta);
        }


        // --------------------------- STOCK MÍNIMO -----------------------------

        [HttpGet]
        public IActionResult InventarioMinimo(int id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var modelo = datosInventario(id);

            if (modelo == null) return NotFound();

            return View(modelo);
        }

        // Guarda solo el mínimo de esa fila: no toca el stock ni el resto del inventario.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult InventarioMinimo(InventarioMinimoViewModel modelo)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            // Sucursal, SKU y stock actual no vienen del formulario: se releen de la base.
            var datos = datosInventario(modelo.Id);

            if (datos == null) return NotFound();

            if (!ModelState.IsValid)
            {
                datos.StockMinimo = modelo.StockMinimo;
                return View(datos);
            }

            var fila = _context.Inventario.FirstOrDefault(i => i.id == modelo.Id && i.estado == 1);

            if (fila == null) return NotFound();

            fila.stockMinimo = modelo.StockMinimo;
            _context.SaveChanges();

            TempData["ok"] = "Mínimo actualizado: " + modelo.StockMinimo.ToString("N0") +
                             " unidad(es) para " + datos.Sku + " en " + datos.Sucursal + ".";

            return RedirectToAction("Inventario");
        }

        // Fila de inventario con los datos que muestra el formulario del mínimo.
        private InventarioMinimoViewModel? datosInventario(int id)
        {
            return (from i in _context.Inventario
                    join s in _context.Sucursal on i.idSucursal equals s.id
                    join p in _context.Pantalla on i.idPantalla equals p.id
                    where i.id == id && i.estado == 1
                    select new InventarioMinimoViewModel
                    {
                        Id = i.id,
                        Sucursal = s.nombre,
                        Sku = p.sku,
                        Descripcion = p.descripcion,
                        StockActual = i.stockActual,

                        // El mínimo se maneja en unidades enteras (ver el view model).
                        StockMinimo = (int)i.stockMinimo
                    }).FirstOrDefault();
        }


        // ------------------------------- MARCAS -------------------------------

        [HttpGet]
        public IActionResult Marcas(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta = from m in _context.Marca
                           where m.estado == 1
                           select new
                           {
                               m.id,
                               m.nombre,
                               Modelos = _context.Modelo.Count(x => x.idMarca == m.id && x.estado == 1)
                           };

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";
                consulta = consulta.Where(x => EF.Functions.Like(x.nombre, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.nombre), pagina);

            return Lista("Marcas", "Marcas", parametro,
                new[] { "N.º", "Marca", "Modelos registrados" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.nombre,
                    x.Modelos.ToString()
                }).ToList(),
                pag,
                accionEditar: "Marca",
                textoNuevo: "Nueva marca",
                accionEliminar: "EliminarMarca",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // ------------------------------- MODELOS ------------------------------

        [HttpGet]
        public IActionResult Modelos(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta =
                from m in _context.Modelo
                join ma in _context.Marca on m.idMarca equals ma.id
                where m.estado == 1
                select new { m.id, Marca = ma.nombre, m.nombre };

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.nombre, patron) ||
                    EF.Functions.Like(x.Marca, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.Marca).ThenBy(x => x.nombre), pagina);

            return Lista("Modelos", "Modelos", parametro,
                new[] { "N.º", "Marca", "Modelo" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.Marca,
                    x.nombre
                }).ToList(),
                pag,
                accionEditar: "Modelo",
                textoNuevo: "Nuevo modelo",
                accionEliminar: "EliminarModelo",
                ids: pag.datos.Select(x => x.id).ToList());
        }


        // ---------------------- MARCAS: ALTA, EDICIÓN Y BAJA -------------------

        // Formulario de la marca. Con "id" carga una marca existente.
        [HttpGet]
        public IActionResult Marca(int? id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var modelo = new MarcaFormViewModel();

            if (id.HasValue)
            {
                var marca = _context.Marca.FirstOrDefault(x => x.id == id.Value && x.estado == 1);

                if (marca == null) return NotFound();

                modelo.Id = marca.id;
                modelo.Nombre = marca.nombre;
            }

            return View(modelo);
        }

        // Guarda la marca: el nombre es obligatorio y no se repite entre las activas.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarMarca(MarcaFormViewModel marcaForm)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            // El parámetro no se llama "modelo" para no chocar con la clase Modelo.
            var modelo = marcaForm;

            modelo.Nombre = (modelo.Nombre ?? string.Empty).Trim();

            if (modelo.Nombre.Length == 0)
                ModelState.AddModelError(nameof(modelo.Nombre), "Ingrese el nombre de la marca.");
            else
            {
                var repetidas = _context.Marca
                    .Where(x => x.estado == 1 && x.nombre.ToLower() == modelo.Nombre.ToLower());

                if (modelo.Id.HasValue)
                    repetidas = repetidas.Where(x => x.id != modelo.Id.Value);

                if (repetidas.Any())
                    ModelState.AddModelError(nameof(modelo.Nombre), "Ya existe una marca con ese nombre.");
            }

            if (!ModelState.IsValid)
                return View("Marca", modelo);

            string usuario = HttpContext.Session.GetString("usuario") ?? string.Empty;

            if (modelo.Id.HasValue)
            {
                var marca = _context.Marca.FirstOrDefault(x => x.id == modelo.Id.Value && x.estado == 1);

                if (marca == null) return NotFound();

                marca.nombre = modelo.Nombre;
                marca.usuarioRegistro = usuario;

                _context.SaveChanges();

                TempData["ok"] = "Marca actualizada correctamente.";
            }
            else
            {
                _context.Marca.Add(new Marca
                {
                    nombre = modelo.Nombre,
                    usuarioRegistro = usuario,
                    fechaRegistro = DateTime.Now,
                    estado = 1
                });

                _context.SaveChanges();

                TempData["ok"] = "Marca registrada correctamente.";
            }

            return RedirectToAction(nameof(Marcas));
        }

        // Baja lógica. Una marca con modelos activos no se puede dar de baja.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EliminarMarca(int id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var marca = _context.Marca.FirstOrDefault(x => x.id == id && x.estado == 1);

            if (marca == null) return NotFound();

            int modelos = _context.Modelo.Count(x => x.idMarca == id && x.estado == 1);

            if (modelos > 0)
            {
                TempData["error"] = "No se puede dar de baja la marca " + marca.nombre +
                                    ": tiene " + modelos + " modelo(s) activo(s).";

                return RedirectToAction(nameof(Marcas));
            }

            marca.estado = -1;
            marca.usuarioRegistro = HttpContext.Session.GetString("usuario") ?? string.Empty;

            _context.SaveChanges();

            TempData["ok"] = "Marca dada de baja correctamente.";
            return RedirectToAction(nameof(Marcas));
        }


        // ---------------------- MODELOS: ALTA, EDICIÓN Y BAJA ------------------

        // Formulario del modelo. Con "id" carga uno existente.
        [HttpGet]
        public IActionResult Modelo(int? id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var modelo = new ModeloFormViewModel();

            if (id.HasValue)
            {
                var fila = _context.Modelo.FirstOrDefault(x => x.id == id.Value && x.estado == 1);

                if (fila == null) return NotFound();

                modelo.Id = fila.id;
                modelo.IdMarca = fila.idMarca;
                modelo.Nombre = fila.nombre;
            }

            PrepararModelo(modelo);
            return View(modelo);
        }

        // Guarda el modelo: depende de una marca activa y no se repite dentro de ella.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarModelo(ModeloFormViewModel modelo)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            modelo.Nombre = (modelo.Nombre ?? string.Empty).Trim();

            if (modelo.Nombre.Length == 0)
                ModelState.AddModelError(nameof(modelo.Nombre), "Ingrese el nombre del modelo.");

            bool marcaValida = modelo.IdMarca.HasValue &&
                               _context.Marca.Any(x => x.id == modelo.IdMarca.Value && x.estado == 1);

            if (!marcaValida)
                ModelState.AddModelError(nameof(modelo.IdMarca), "Seleccione una marca activa.");

            if (modelo.Nombre.Length > 0 && marcaValida)
            {
                var repetidos = _context.Modelo.Where(x =>
                    x.estado == 1 &&
                    x.idMarca == modelo.IdMarca!.Value &&
                    x.nombre.ToLower() == modelo.Nombre.ToLower());

                if (modelo.Id.HasValue)
                    repetidos = repetidos.Where(x => x.id != modelo.Id.Value);

                if (repetidos.Any())
                    ModelState.AddModelError(nameof(modelo.Nombre), "Esa marca ya tiene un modelo con ese nombre.");
            }

            if (!ModelState.IsValid)
            {
                PrepararModelo(modelo);
                return View("Modelo", modelo);
            }

            string usuario = HttpContext.Session.GetString("usuario") ?? string.Empty;

            if (modelo.Id.HasValue)
            {
                var fila = _context.Modelo.FirstOrDefault(x => x.id == modelo.Id.Value && x.estado == 1);

                if (fila == null) return NotFound();

                fila.idMarca = modelo.IdMarca!.Value;
                fila.nombre = modelo.Nombre;
                fila.usuarioRegistro = usuario;

                _context.SaveChanges();

                TempData["ok"] = "Modelo actualizado correctamente.";
            }
            else
            {
                _context.Modelo.Add(new Modelo
                {
                    idMarca = modelo.IdMarca!.Value,
                    nombre = modelo.Nombre,
                    usuarioRegistro = usuario,
                    fechaRegistro = DateTime.Now,
                    estado = 1
                });

                _context.SaveChanges();

                TempData["ok"] = "Modelo registrado correctamente.";
            }

            return RedirectToAction(nameof(Modelos));
        }

        // Baja lógica. Un modelo que todavía usa alguna pantalla no se da de baja.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EliminarModelo(int id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var fila = _context.Modelo.FirstOrDefault(x => x.id == id && x.estado == 1);

            if (fila == null) return NotFound();

            int pantallas = _context.Compatibilidad.Count(x => x.idModelo == id && x.estado == 1);

            if (pantallas > 0)
            {
                TempData["error"] = "No se puede dar de baja el modelo " + fila.nombre +
                                    ": lo usan " + pantallas + " pantalla(s) del catálogo.";

                return RedirectToAction(nameof(Modelos));
            }

            fila.estado = -1;
            fila.usuarioRegistro = HttpContext.Session.GetString("usuario") ?? string.Empty;

            _context.SaveChanges();

            TempData["ok"] = "Modelo dado de baja correctamente.";
            return RedirectToAction(nameof(Modelos));
        }

        // Marcas activas del desplegable del modelo.
        private void PrepararModelo(ModeloFormViewModel modelo)
        {
            modelo.Marcas = _context.Marca
                .Where(x => x.estado == 1)
                .OrderBy(x => x.nombre)
                .ToList();
        }


        // ----------------------------- SUCURSALES -----------------------------

        [HttpGet]
        public IActionResult Sucursales(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta = _context.Sucursal
                .Where(x => x.estado == 1)
                .Select(x => new { x.id, x.nombre, x.ciudad, x.direccion, x.telefono });

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";

                consulta = consulta.Where(x =>
                    EF.Functions.Like(x.nombre, patron) ||
                    EF.Functions.Like(x.ciudad, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.nombre), pagina);

            return Lista("Sucursales", "Sucursales", parametro,
                new[] { "N.º", "Sucursal", "Ciudad", "Dirección", "Teléfono" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.nombre,
                    x.ciudad ?? "—",
                    x.direccion ?? "—",
                    x.telefono ?? "—"
                }).ToList(),
                pag,
                tarjetas: pag.datos.Select(x => new TarjetaItem
                {
                    Id = x.id,
                    Titulo = x.nombre,
                    Icono = "bi-shop",
                    Datos = new List<DatoTarjeta>
                    {
                        new DatoTarjeta { Icono = "bi-geo-alt", Texto = x.ciudad ?? "Sin ciudad registrada" },
                        new DatoTarjeta { Icono = "bi-signpost-split", Texto = x.direccion ?? "Sin dirección registrada" },
                        new DatoTarjeta { Icono = "bi-telephone", Texto = x.telefono ?? "Sin teléfono registrado" }
                    }
                }).ToList());
        }


        // -------------------------------- ROLES -------------------------------

        [HttpGet]
        public IActionResult Roles(string parametro, int pagina = 1)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            parametro = (parametro ?? string.Empty).Trim();

            var consulta = from r in _context.Rol
                           where r.estado == 1
                           select new
                           {
                               r.id,
                               r.nombre,
                               r.descripcion,
                               Usuarios = _context.Usuario.Count(x => x.idRol == r.id && x.estado == 1)
                           };

            if (parametro.Length > 0)
            {
                string patron = "%" + parametro.Replace(" ", "%") + "%";
                consulta = consulta.Where(x => EF.Functions.Like(x.nombre, patron));
            }

            var pag = Paginar(consulta.OrderBy(x => x.nombre), pagina);

            return Lista("Roles", "Roles", parametro,
                new[] { "N.º", "Rol", "Descripción", "Usuarios" },
                pag.datos.Select(x => new[]
                {
                    x.id.ToString(),
                    x.nombre,
                    x.descripcion ?? "—",
                    x.Usuarios.ToString()
                }).ToList(),
                pag,
                tarjetas: pag.datos.Select(x => new TarjetaItem
                {
                    Id = x.id,
                    Titulo = x.nombre,
                    Icono = "bi-shield-lock",
                    Descripcion = string.IsNullOrWhiteSpace(x.descripcion)
                        ? "Sin descripción registrada"
                        : x.descripcion,
                    Etiqueta = x.Usuarios == 1 ? "1 usuario" : x.Usuarios + " usuarios"
                }).ToList());
        }


        // ------------------ CLIENTES: ALTA, EDICIÓN Y BAJA ------------------

        // Formulario del cliente. Con "id" carga un cliente existente (rellena todos
        // los campos) y con "buscar" trae coincidencias por nombre o CI/NIT.
        [HttpGet]
        public IActionResult Cliente(int? id, string? buscar)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            var modelo = new ClienteFormViewModel { Buscar = (buscar ?? string.Empty).Trim() };

            if (id.HasValue)
            {
                var cliente = _context.Cliente.FirstOrDefault(x => x.id == id.Value && x.estado == 1);

                if (cliente == null) return NotFound();

                modelo.Id = cliente.id;
                modelo.NitCi = cliente.nitCi ?? string.Empty;
                modelo.Nombres = cliente.nombres;
                modelo.PrimerApellido = cliente.primerApellido;
                modelo.SegundoApellido = cliente.segundoApellido;
                modelo.RazonSocial = cliente.razonSocial;
                modelo.Telefono = cliente.telefono;
                modelo.Direccion = cliente.direccion;
                modelo.TipoCliente = cliente.tipoCliente;
            }

            PrepararCliente(modelo);
            return View(modelo);
        }

        // Guarda el cliente con las reglas de ClienteCln.crear / ClienteCln.actualizar:
        // CI/NIT único, estado activo y usuario que lo registra.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarCliente(ClienteFormViewModel modelo)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            modelo.NitCi = (modelo.NitCi ?? string.Empty).Trim();
            modelo.Buscar = (modelo.Buscar ?? string.Empty).Trim();

            if (modelo.NitCi.Length == 0)
                ModelState.AddModelError(nameof(modelo.NitCi), "Ingrese el CI/NIT del cliente.");
            else if (!modelo.NitCi.All(char.IsDigit))
                ModelState.AddModelError(nameof(modelo.NitCi), "El CI/NIT solo admite números.");

            bool tieneNombre = !string.IsNullOrWhiteSpace(modelo.Nombres) ||
                               !string.IsNullOrWhiteSpace(modelo.RazonSocial);

            if (!tieneNombre)
                ModelState.AddModelError(nameof(modelo.Nombres), "Ingrese el nombre o la razón social del cliente.");

            if (string.IsNullOrWhiteSpace(modelo.TipoCliente))
                ModelState.AddModelError(nameof(modelo.TipoCliente), "Seleccione el tipo de cliente.");

            // Mismo control de duplicados que hace el escritorio antes de insertar.
            if (modelo.NitCi.Length > 0)
            {
                var repetidos = _context.Cliente.Where(x => x.estado == 1 && x.nitCi == modelo.NitCi);

                if (modelo.Id.HasValue)
                    repetidos = repetidos.Where(x => x.id != modelo.Id.Value);

                if (repetidos.Any())
                    ModelState.AddModelError(nameof(modelo.NitCi), "Ya existe un cliente con ese CI/NIT.");
            }

            if (!ModelState.IsValid)
            {
                PrepararCliente(modelo);
                return View("Cliente", modelo);
            }

            string usuario = HttpContext.Session.GetString("usuario") ?? string.Empty;

            if (modelo.Id.HasValue)
            {
                var cliente = _context.Cliente.FirstOrDefault(x => x.id == modelo.Id.Value && x.estado == 1);

                if (cliente == null) return NotFound();

                cliente.nitCi = modelo.NitCi;
                cliente.nombres = modelo.Nombres?.Trim();
                cliente.primerApellido = modelo.PrimerApellido?.Trim();
                cliente.segundoApellido = modelo.SegundoApellido?.Trim();
                cliente.razonSocial = modelo.RazonSocial?.Trim();
                cliente.telefono = modelo.Telefono?.Trim();
                cliente.direccion = modelo.Direccion?.Trim();
                cliente.tipoCliente = modelo.TipoCliente;

                _context.SaveChanges();

                TempData["ok"] = "Cliente actualizado correctamente.";
            }
            else
            {
                _context.Cliente.Add(new Cliente
                {
                    nitCi = modelo.NitCi,
                    nombres = modelo.Nombres?.Trim(),
                    primerApellido = modelo.PrimerApellido?.Trim(),
                    segundoApellido = modelo.SegundoApellido?.Trim(),
                    razonSocial = modelo.RazonSocial?.Trim(),
                    telefono = modelo.Telefono?.Trim(),
                    direccion = modelo.Direccion?.Trim(),
                    tipoCliente = modelo.TipoCliente,
                    usuarioRegistro = usuario,
                    fechaRegistro = DateTime.Now,
                    estado = 1
                });

                _context.SaveChanges();

                TempData["ok"] = "Cliente registrado correctamente.";
            }

            return RedirectToAction(nameof(Clientes));
        }

        // Baja lógica, igual que ClienteCln.eliminar: no se borra la fila.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EliminarCliente(int id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            var cliente = _context.Cliente.FirstOrDefault(x => x.id == id && x.estado == 1);

            if (cliente == null) return NotFound();

            cliente.estado = -1;
            cliente.usuarioRegistro = HttpContext.Session.GetString("usuario") ?? string.Empty;

            _context.SaveChanges();

            TempData["ok"] = "Cliente dado de baja correctamente.";
            return RedirectToAction(nameof(Clientes));
        }

        // Tipos de cliente del desplegable y coincidencias del buscador por nombre o CI/NIT.
        private void PrepararCliente(ClienteFormViewModel modelo)
        {
            modelo.Buscar = (modelo.Buscar ?? string.Empty).Trim();

            // Igual que ClienteCln.listarTiposClienteCombo: los tipos que ya existen.
            modelo.Tipos = _context.Cliente
                .Where(x => x.estado == 1 && x.tipoCliente != null && x.tipoCliente != "")
                .Select(x => x.tipoCliente!)
                .Distinct()
                .OrderBy(x => x)
                .ToList();

            if (!string.IsNullOrWhiteSpace(modelo.TipoCliente) && !modelo.Tipos.Contains(modelo.TipoCliente))
                modelo.Tipos.Add(modelo.TipoCliente);

            if (modelo.Buscar.Length < 2)
                return;

            string patron = "%" + modelo.Buscar.Replace(" ", "%") + "%";

            modelo.Sugerencias = _context.Cliente
                .Where(x => x.estado == 1)
                .Where(x =>
                    EF.Functions.Like(x.nitCi, patron) ||
                    EF.Functions.Like(x.nombres, patron) ||
                    EF.Functions.Like(x.primerApellido, patron) ||
                    EF.Functions.Like(x.razonSocial, patron))
                .OrderBy(x => x.nombres)
                .ThenBy(x => x.razonSocial)
                .Take(8)
                .ToList()
                .Select(x => new SugerenciaCliente
                {
                    Id = x.id,
                    Texto = NombreParaMostrar(x) + " · CI/NIT " + x.nitCi
                })
                .ToList();
        }

        // Nombre con el que se reconoce a un cliente (razón social o nombre y apellido).
        private static string NombreParaMostrar(Cliente cliente)
        {
            if (!string.IsNullOrWhiteSpace(cliente.razonSocial))
                return cliente.razonSocial;

            return (cliente.nombres + " " + cliente.primerApellido).Trim();
        }



        // ------------------ EMPLEADOS: ALTA, EDICIÓN Y BAJA ------------------

        // Formulario del empleado. Con "id" carga un empleado existente.
        [HttpGet]
        public IActionResult Empleado(int? id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var modelo = new EmpleadoFormViewModel();

            if (id.HasValue)
            {
                var empleado = _context.Empleado.FirstOrDefault(x => x.id == id.Value && x.estado == 1);

                if (empleado == null) return NotFound();

                modelo.Id = empleado.id;
                modelo.Nombres = empleado.nombres;
                modelo.PrimerApellido = empleado.primerApellido;
                modelo.SegundoApellido = empleado.segundoApellido;
                modelo.Ci = empleado.ci;
                modelo.Celular = empleado.celular.HasValue
                    ? empleado.celular.Value.ToString(CultureInfo.InvariantCulture)
                    : string.Empty;
                modelo.Direccion = empleado.direccion;
                modelo.Cargo = empleado.cargo;
                modelo.IdSucursal = empleado.idSucursal;
            }

            PrepararEmpleado(modelo);
            return View(modelo);
        }

        // Guarda el empleado con las reglas de EmpleadoCln.crear / actualizar:
        // CI único, sucursal activa y usuario que lo registra.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarEmpleado(EmpleadoFormViewModel modelo)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            modelo.Nombres = (modelo.Nombres ?? string.Empty).Trim();
            modelo.PrimerApellido = (modelo.PrimerApellido ?? string.Empty).Trim();
            modelo.SegundoApellido = (modelo.SegundoApellido ?? string.Empty).Trim();
            modelo.Ci = (modelo.Ci ?? string.Empty).Trim();
            modelo.Celular = (modelo.Celular ?? string.Empty).Trim();
            modelo.Direccion = (modelo.Direccion ?? string.Empty).Trim();
            modelo.Cargo = (modelo.Cargo ?? string.Empty).Trim();

            if (modelo.Nombres.Length == 0)
                ModelState.AddModelError(nameof(modelo.Nombres), "Ingrese los nombres del empleado.");

            if (modelo.PrimerApellido.Length == 0)
                ModelState.AddModelError(nameof(modelo.PrimerApellido), "Ingrese el primer apellido del empleado.");

            // Mismo control de duplicados que hace el escritorio antes de insertar.
            if (modelo.Ci.Length == 0)
                ModelState.AddModelError(nameof(modelo.Ci), "Ingrese el CI del empleado.");
            else if (!modelo.Ci.All(char.IsDigit))
                ModelState.AddModelError(nameof(modelo.Ci), "El CI solo admite números.");
            else
            {
                var repetidos = _context.Empleado.Where(x => x.estado == 1 && x.ci == modelo.Ci);

                if (modelo.Id.HasValue)
                    repetidos = repetidos.Where(x => x.id != modelo.Id.Value);

                if (repetidos.Any())
                    ModelState.AddModelError(nameof(modelo.Ci), "Ya existe un empleado con ese CI.");
            }

            long? celular = null;

            if (modelo.Celular.Length > 0)
            {
                if (!modelo.Celular.All(char.IsDigit))
                    ModelState.AddModelError(nameof(modelo.Celular), "El celular solo admite números.");
                else if (modelo.Celular.Length < 6 || modelo.Celular.Length > 9)
                    ModelState.AddModelError(nameof(modelo.Celular), "El celular debe tener entre 6 y 9 dígitos.");
                else
                    celular = long.Parse(modelo.Celular, CultureInfo.InvariantCulture);
            }

            bool sucursalValida = modelo.IdSucursal.HasValue &&
                                  _context.Sucursal.Any(x => x.id == modelo.IdSucursal.Value && x.estado == 1);

            if (!sucursalValida)
                ModelState.AddModelError(nameof(modelo.IdSucursal), "Seleccione una sucursal activa.");

            if (!ModelState.IsValid)
            {
                PrepararEmpleado(modelo);
                return View("Empleado", modelo);
            }

            string usuario = HttpContext.Session.GetString("usuario") ?? string.Empty;

            if (modelo.Id.HasValue)
            {
                var empleado = _context.Empleado.FirstOrDefault(x => x.id == modelo.Id.Value && x.estado == 1);

                if (empleado == null) return NotFound();

                empleado.idSucursal = modelo.IdSucursal!.Value;
                empleado.nombres = modelo.Nombres;
                empleado.primerApellido = modelo.PrimerApellido;
                empleado.segundoApellido = Opcional(modelo.SegundoApellido);
                empleado.ci = modelo.Ci;
                empleado.celular = celular;
                empleado.direccion = Opcional(modelo.Direccion);
                empleado.cargo = Opcional(modelo.Cargo);
                empleado.usuarioRegistro = usuario;

                _context.SaveChanges();

                TempData["ok"] = "Empleado actualizado correctamente.";
            }
            else
            {
                _context.Empleado.Add(new Empleado
                {
                    idSucursal = modelo.IdSucursal!.Value,
                    nombres = modelo.Nombres,
                    primerApellido = modelo.PrimerApellido,
                    segundoApellido = Opcional(modelo.SegundoApellido),
                    ci = modelo.Ci,
                    celular = celular,
                    direccion = Opcional(modelo.Direccion),
                    cargo = Opcional(modelo.Cargo),
                    usuarioRegistro = usuario,
                    fechaRegistro = DateTime.Now,
                    estado = 1
                });

                _context.SaveChanges();

                TempData["ok"] = "Empleado registrado correctamente.";
            }

            return RedirectToAction(nameof(Empleados));
        }

        // Baja lógica, igual que EmpleadoCln.eliminar: no se borra la fila.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EliminarEmpleado(int id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var empleado = _context.Empleado.FirstOrDefault(x => x.id == id && x.estado == 1);

            if (empleado == null) return NotFound();

            empleado.estado = -1;
            empleado.usuarioRegistro = HttpContext.Session.GetString("usuario") ?? string.Empty;

            _context.SaveChanges();

            TempData["ok"] = "Empleado dado de baja correctamente.";
            return RedirectToAction(nameof(Empleados));
        }

        // Sucursales activas del desplegable (EmpleadoCln.listarSucursalCombo).
        private void PrepararEmpleado(EmpleadoFormViewModel modelo)
        {
            modelo.Sucursales = _context.Sucursal
                .Where(x => x.estado == 1)
                .OrderBy(x => x.nombre)
                .ToList();
        }


        // ------------------ PROVEEDORES: ALTA, EDICIÓN Y BAJA -----------------

        // Formulario del proveedor. Con "id" carga uno existente.
        [HttpGet]
        public IActionResult Proveedor(int? id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var modelo = new ProveedorFormViewModel();

            if (id.HasValue)
            {
                var proveedor = _context.Proveedor.FirstOrDefault(x => x.id == id.Value && x.estado == 1);

                if (proveedor == null) return NotFound();

                modelo.Id = proveedor.id;
                modelo.RazonSocial = proveedor.razonSocial;
                modelo.Pais = proveedor.pais;
                modelo.ContactoPersona = proveedor.contactoPersona;
                modelo.Telefono = proveedor.telefono;
            }

            return View(modelo);
        }

        // Guarda el proveedor con las reglas de ProveedorCln.crear / actualizar:
        // la razón social es obligatoria y no se repite.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarProveedor(ProveedorFormViewModel modelo)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            modelo.RazonSocial = (modelo.RazonSocial ?? string.Empty).Trim();
            modelo.Pais = (modelo.Pais ?? string.Empty).Trim();
            modelo.ContactoPersona = (modelo.ContactoPersona ?? string.Empty).Trim();
            modelo.Telefono = (modelo.Telefono ?? string.Empty).Trim();

            if (modelo.RazonSocial.Length == 0)
                ModelState.AddModelError(nameof(modelo.RazonSocial), "Ingrese la razón social del proveedor.");
            else
            {
                var repetidos = _context.Proveedor.Where(x => x.estado == 1 && x.razonSocial == modelo.RazonSocial);

                if (modelo.Id.HasValue)
                    repetidos = repetidos.Where(x => x.id != modelo.Id.Value);

                if (repetidos.Any())
                    ModelState.AddModelError(nameof(modelo.RazonSocial), "Ya existe un proveedor con esa razón social.");
            }

            if (!ModelState.IsValid)
                return View("Proveedor", modelo);

            string usuario = HttpContext.Session.GetString("usuario") ?? string.Empty;

            if (modelo.Id.HasValue)
            {
                var proveedor = _context.Proveedor.FirstOrDefault(x => x.id == modelo.Id.Value && x.estado == 1);

                if (proveedor == null) return NotFound();

                proveedor.razonSocial = modelo.RazonSocial;
                proveedor.pais = Opcional(modelo.Pais);
                proveedor.contactoPersona = Opcional(modelo.ContactoPersona);
                proveedor.telefono = Opcional(modelo.Telefono);

                _context.SaveChanges();

                TempData["ok"] = "Proveedor actualizado correctamente.";
            }
            else
            {
                _context.Proveedor.Add(new Proveedor
                {
                    razonSocial = modelo.RazonSocial,
                    pais = Opcional(modelo.Pais),
                    contactoPersona = Opcional(modelo.ContactoPersona),
                    telefono = Opcional(modelo.Telefono),
                    usuarioRegistro = usuario,
                    fechaRegistro = DateTime.Now,
                    estado = 1
                });

                _context.SaveChanges();

                TempData["ok"] = "Proveedor registrado correctamente.";
            }

            return RedirectToAction(nameof(Proveedores));
        }

        // Baja lógica, igual que ProveedorCln.eliminar.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EliminarProveedor(int id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var proveedor = _context.Proveedor.FirstOrDefault(x => x.id == id && x.estado == 1);

            if (proveedor == null) return NotFound();

            proveedor.estado = -1;
            proveedor.usuarioRegistro = HttpContext.Session.GetString("usuario") ?? string.Empty;

            _context.SaveChanges();

            TempData["ok"] = "Proveedor dado de baja correctamente.";
            return RedirectToAction(nameof(Proveedores));
        }


        // -------------------- USUARIOS: ALTA, EDICIÓN Y BAJA -------------------

        // Formulario del usuario. Con "id" carga uno existente.
        [HttpGet]
        public IActionResult Usuario(int? id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var modelo = new UsuarioFormViewModel();

            if (id.HasValue)
            {
                var usuario = _context.Usuario.FirstOrDefault(x => x.id == id.Value && x.estado == 1);

                if (usuario == null) return NotFound();

                modelo.Id = usuario.id;
                modelo.IdEmpleado = usuario.idEmpleado;
                modelo.IdRol = usuario.idRol;
                modelo.NombreUsuario = usuario.nombreUsuario;
                modelo.EsUsuarioActual = usuario.nombreUsuario ==
                                         (HttpContext.Session.GetString("usuario") ?? string.Empty);
            }

            PrepararUsuario(modelo);
            return View(modelo);
        }

        // Guarda el usuario con las reglas de UsuarioCln.crear / actualizar: el nombre
        // no se repite, el rol y el empleado son obligatorios y la clave se cifra con
        // el mismo algoritmo del escritorio. Al editar, la clave vacía no se cambia.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarUsuario(UsuarioFormViewModel modelo)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            modelo.NombreUsuario = (modelo.NombreUsuario ?? string.Empty).Trim();
            modelo.Clave = (modelo.Clave ?? string.Empty).Trim();

            if (modelo.NombreUsuario.Length == 0)
                ModelState.AddModelError(nameof(modelo.NombreUsuario), "Ingrese el nombre de usuario.");
            else
            {
                var repetidos = _context.Usuario.Where(x => x.estado == 1 && x.nombreUsuario == modelo.NombreUsuario);

                if (modelo.Id.HasValue)
                    repetidos = repetidos.Where(x => x.id != modelo.Id.Value);

                if (repetidos.Any())
                    ModelState.AddModelError(nameof(modelo.NombreUsuario), "Ya existe un usuario con ese nombre.");
            }

            bool empleadoValido = modelo.IdEmpleado.HasValue &&
                                  _context.Empleado.Any(x => x.id == modelo.IdEmpleado.Value && x.estado == 1);

            if (!empleadoValido)
                ModelState.AddModelError(nameof(modelo.IdEmpleado), "Seleccione un empleado activo.");

            bool rolValido = modelo.IdRol.HasValue &&
                             _context.Rol.Any(x => x.id == modelo.IdRol.Value && x.estado == 1);

            if (!rolValido)
                ModelState.AddModelError(nameof(modelo.IdRol), "Seleccione un rol activo.");

            // La clave solo es obligatoria al crear: al editar, vacía significa "no cambiar".
            if (!modelo.Id.HasValue && modelo.Clave.Length == 0)
                ModelState.AddModelError(nameof(modelo.Clave), "Ingrese la contraseña del usuario.");

            if (!ModelState.IsValid)
            {
                PrepararUsuario(modelo);
                return View("Usuario", modelo);
            }

            string usuarioLog = HttpContext.Session.GetString("usuario") ?? string.Empty;

            if (modelo.Id.HasValue)
            {
                var usuario = _context.Usuario.FirstOrDefault(x => x.id == modelo.Id.Value && x.estado == 1);

                if (usuario == null) return NotFound();

                usuario.idEmpleado = modelo.IdEmpleado!.Value;
                usuario.idRol = modelo.IdRol!.Value;
                usuario.nombreUsuario = modelo.NombreUsuario;

                if (modelo.Clave.Length > 0)
                    usuario.clave = Clave.Cifrar(modelo.Clave);

                usuario.usuarioRegistro = usuarioLog;

                _context.SaveChanges();

                TempData["ok"] = "Usuario actualizado correctamente.";
            }
            else
            {
                _context.Usuario.Add(new Usuario
                {
                    idEmpleado = modelo.IdEmpleado!.Value,
                    idRol = modelo.IdRol!.Value,
                    nombreUsuario = modelo.NombreUsuario,
                    clave = Clave.Cifrar(modelo.Clave),
                    usuarioRegistro = usuarioLog,
                    fechaRegistro = DateTime.Now,
                    estado = 1
                });

                _context.SaveChanges();

                TempData["ok"] = "Usuario registrado correctamente.";
            }

            return RedirectToAction(nameof(Usuarios));
        }

        // Baja lógica, igual que UsuarioCln.eliminar. La cuenta con la que se está
        // trabajando no se puede desactivar: dejaría el panel sin acceso.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EliminarUsuario(int id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var usuario = _context.Usuario.FirstOrDefault(x => x.id == id && x.estado == 1);

            if (usuario == null) return NotFound();

            if (usuario.nombreUsuario == (HttpContext.Session.GetString("usuario") ?? string.Empty))
                return RedirectToAction(nameof(Usuario), new { id });

            usuario.estado = -1;
            usuario.usuarioRegistro = HttpContext.Session.GetString("usuario") ?? string.Empty;

            _context.SaveChanges();

            TempData["ok"] = "Usuario dado de baja correctamente.";
            return RedirectToAction(nameof(Usuarios));
        }

        // Empleados y roles activos de los desplegables (UsuarioCln.listarEmpleadosCombo
        // y listarRolesCombo).
        private void PrepararUsuario(UsuarioFormViewModel modelo)
        {
            modelo.Empleados = _context.Empleado
                .Where(x => x.estado == 1)
                .OrderBy(x => x.nombres)
                .ThenBy(x => x.primerApellido)
                .ToList();

            modelo.Roles = _context.Rol
                .Where(x => x.estado == 1)
                .OrderBy(x => x.nombre)
                .ToList();
        }


        // -------------------- PANTALLAS: ALTA, EDICIÓN Y BAJA ------------------

        // Formulario de la pantalla. Con "id" carga una existente junto con su marca
        // y modelo (los de la tabla Compatibilidad, que usa el catálogo).
        [HttpGet]
        public IActionResult Pantalla(int? id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var modelo = new PantallaFormViewModel();

            if (id.HasValue)
            {
                // Calidad y tecnología incluidas: el formulario las muestra en sus
                // desplegables.
                var pantalla = _context.Pantalla
                    .Include(x => x.Calidad)
                    .Include(x => x.Tecnologia)
                    .FirstOrDefault(x => x.id == id.Value && x.estado == 1);

                if (pantalla == null) return NotFound();

                modelo.Id = pantalla.id;
                modelo.Sku = pantalla.sku;
                modelo.Descripcion = pantalla.descripcion;
                modelo.Calidad = pantalla.Calidad?.nombre ?? string.Empty;
                modelo.Tecnologia = pantalla.Tecnologia?.nombre ?? string.Empty;
                modelo.PrecioVenta = pantalla.precioVenta.ToString("0.00", CultureInfo.InvariantCulture);
                modelo.StockTotal = pantalla.stockTotal;

                var compatible = (from c in _context.Compatibilidad
                                  join m in _context.Modelo on c.idModelo equals m.id
                                  join ma in _context.Marca on m.idMarca equals ma.id
                                  where c.idPantalla == pantalla.id && c.estado == 1
                                  select new { Marca = ma.nombre, Modelo = m.nombre }).FirstOrDefault();

                if (compatible != null)
                {
                    modelo.Marca = compatible.Marca;
                    modelo.Modelo = compatible.Modelo;
                }
            }

            PrepararPantalla(modelo);
            return View(modelo);
        }

        // Guarda la pantalla con las reglas de PantallaCln: SKU único, marca y modelo
        // se registran en Compatibilidad (creándolos si no existen) y el stock no se
        // toca (arranca en 0 y lo mueven compras y ventas).
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult GuardarPantalla(PantallaFormViewModel datos)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            // El parámetro no se llama "modelo" a propósito: la clase tiene una
            // propiedad Modelo y MVC avisa que el binding puede confundir ambos nombres.
            var modelo = datos;

            modelo.Sku = (modelo.Sku ?? string.Empty).Trim();
            modelo.Descripcion = (modelo.Descripcion ?? string.Empty).Trim();
            modelo.Calidad = (modelo.Calidad ?? string.Empty).Trim();
            modelo.Tecnologia = (modelo.Tecnologia ?? string.Empty).Trim();
            modelo.PrecioVenta = (modelo.PrecioVenta ?? string.Empty).Trim();
            modelo.Marca = (modelo.Marca ?? string.Empty).Trim();
            modelo.Modelo = (modelo.Modelo ?? string.Empty).Trim();

            if (modelo.Sku.Length == 0)
                ModelState.AddModelError(nameof(modelo.Sku), "Ingrese el SKU de la pantalla.");
            else
            {
                var repetidas = _context.Pantalla.Where(x => x.estado == 1 && x.sku == modelo.Sku);

                if (modelo.Id.HasValue)
                    repetidas = repetidas.Where(x => x.id != modelo.Id.Value);

                if (repetidas.Any())
                    ModelState.AddModelError(nameof(modelo.Sku), "Ya existe una pantalla con ese SKU.");
            }

            if (modelo.Descripcion.Length == 0)
                ModelState.AddModelError(nameof(modelo.Descripcion), "Ingrese la descripción de la pantalla.");

            if (modelo.Calidad.Length == 0)
                ModelState.AddModelError(nameof(modelo.Calidad), "Indique la calidad de la pantalla.");
            else if (!_context.Calidad.Any(x => x.nombre == modelo.Calidad))
                ModelState.AddModelError(nameof(modelo.Calidad), "Elija una calidad de la lista.");

            // La tecnología es opcional: las pantallas ya cargadas no tienen una.
            if (modelo.Tecnologia.Length > 0 && !_context.Tecnologia.Any(x => x.nombre == modelo.Tecnologia))
                ModelState.AddModelError(nameof(modelo.Tecnologia), "Elija una tecnología de la lista.");

            // Precio con punto decimal, como lo envía el input number del navegador.
            decimal precio = 0;
            bool precioValido = decimal.TryParse(modelo.PrecioVenta, NumberStyles.Number,
                                                 CultureInfo.InvariantCulture, out precio);

            if (!precioValido)
                ModelState.AddModelError(nameof(modelo.PrecioVenta), "Ingrese un precio válido (ej. 1500.00).");
            else if (precio < 0 || precio > 9999999.99m)
                ModelState.AddModelError(nameof(modelo.PrecioVenta), "El precio debe estar entre 0 y 9.999.999,99.");

            // El modelo vive dentro de una marca: no se puede guardar uno sin la otra.
            if (modelo.Marca.Length == 0 && modelo.Modelo.Length > 0)
                ModelState.AddModelError(nameof(modelo.Marca), "Indique también la marca del modelo.");

            if (modelo.Marca.Length > 0 && modelo.Modelo.Length == 0)
                ModelState.AddModelError(nameof(modelo.Modelo), "Indique el modelo para esa marca.");

            if (!ModelState.IsValid)
            {
                PrepararPantalla(modelo);
                return View("Pantalla", modelo);
            }

            string usuario = HttpContext.Session.GetString("usuario") ?? string.Empty;

            // Igual que registrarConCompatibilidad: pantalla, marca, modelo y
            // compatibilidad se confirman juntos o no se guarda ninguno.
            using var transaccion = _context.Database.BeginTransaction();

            try
            {
                if (modelo.Id.HasValue)
                {
                    var pantalla = _context.Pantalla.FirstOrDefault(x => x.id == modelo.Id.Value && x.estado == 1);

                    if (pantalla == null) return NotFound();

                    pantalla.sku = modelo.Sku;
                    pantalla.descripcion = modelo.Descripcion;
                    pantalla.idCalidad = _context.Calidad.Where(x => x.nombre == modelo.Calidad).Select(x => x.id).FirstOrDefault();
                    pantalla.idTecnologia = IdTecnologia(modelo.Tecnologia);
                    pantalla.precioVenta = precio;
                    pantalla.usuarioRegistro = usuario;

                    if (modelo.Marca.Length > 0)
                    {
                        int idModelo = AsegurarModelo(modelo.Marca, modelo.Modelo, usuario);

                        var compatible = _context.Compatibilidad
                            .FirstOrDefault(x => x.idPantalla == pantalla.id && x.estado == 1);

                        if (compatible == null)
                        {
                            _context.Compatibilidad.Add(new Compatibilidad
                            {
                                idPantalla = pantalla.id,
                                idModelo = idModelo,
                                usuarioRegistro = usuario,
                                fechaRegistro = DateTime.Now,
                                estado = 1
                            });
                        }
                        else
                        {
                            compatible.idModelo = idModelo;
                        }
                    }
                    else
                    {
                        // Se borraron marca y modelo: la compatibilidad vigente se da de baja.
                        foreach (var compatible in _context.Compatibilidad
                                     .Where(x => x.idPantalla == pantalla.id && x.estado == 1)
                                     .ToList())
                        {
                            compatible.estado = -1;
                        }
                    }

                    _context.SaveChanges();

                    TempData["ok"] = "Pantalla actualizada correctamente.";
                }
                else
                {
                    int? idModelo = null;

                    if (modelo.Marca.Length > 0)
                        idModelo = AsegurarModelo(modelo.Marca, modelo.Modelo, usuario);

                    var nueva = new Pantalla
                    {
                        sku = modelo.Sku,
                        descripcion = modelo.Descripcion,
                        idCalidad = _context.Calidad.Where(x => x.nombre == modelo.Calidad).Select(x => x.id).FirstOrDefault(),
                        idTecnologia = IdTecnologia(modelo.Tecnologia),
                        precioVenta = precio,
                        stockTotal = 0,
                        usuarioRegistro = usuario,
                        fechaRegistro = DateTime.Now,
                        estado = 1
                    };

                    _context.Pantalla.Add(nueva);
                    _context.SaveChanges();

                    if (idModelo.HasValue)
                    {
                        _context.Compatibilidad.Add(new Compatibilidad
                        {
                            idPantalla = nueva.id,
                            idModelo = idModelo.Value,
                            usuarioRegistro = usuario,
                            fechaRegistro = DateTime.Now,
                            estado = 1
                        });

                        _context.SaveChanges();
                    }

                    TempData["ok"] = "Pantalla registrada correctamente.";
                }

                transaccion.Commit();
            }
            catch
            {
                transaccion.Rollback();
                throw;
            }

            return RedirectToAction(nameof(Pantallas));
        }

        // Baja lógica, igual que PantallaCln.eliminar.
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult EliminarPantalla(int id)
        {
            if (!Acceso.HaySesion(HttpContext.Session))
                return RedirectToAction("IniciarSesion", "Account");

            if (!Acceso.PuedeVerAdministracion(HttpContext.Session))
                return View("SinPermiso");

            var pantalla = _context.Pantalla.FirstOrDefault(x => x.id == id && x.estado == 1);

            if (pantalla == null) return NotFound();

            pantalla.estado = -1;
            pantalla.usuarioRegistro = HttpContext.Session.GetString("usuario") ?? string.Empty;

            _context.SaveChanges();

            TempData["ok"] = "Pantalla dada de baja correctamente.";
            return RedirectToAction(nameof(Pantallas));
        }

        // Id de la tecnología elegida; nulo si no se indicó ninguna.
        private int? IdTecnologia(string nombre)
        {
            if (nombre.Length == 0) return null;

            return _context.Tecnologia
                .Where(x => x.nombre == nombre)
                .Select(x => (int?)x.id)
                .FirstOrDefault();
        }

        // Devuelve el id del modelo, creando la marca y el modelo si todavía no existen
        // (o reactivándolos si estaban dados de baja).
        private int AsegurarModelo(string nombreMarca, string nombreModelo, string usuario)
        {
            var marca = _context.Marca.FirstOrDefault(x => x.nombre.ToLower() == nombreMarca.ToLower());

            if (marca == null)
            {
                marca = new Marca
                {
                    nombre = nombreMarca,
                    usuarioRegistro = usuario,
                    fechaRegistro = DateTime.Now,
                    estado = 1
                };

                _context.Marca.Add(marca);
                _context.SaveChanges();
            }
            else if (marca.estado != 1)
            {
                marca.estado = 1;
                marca.usuarioRegistro = usuario;
                _context.SaveChanges();
            }

            var modelo = _context.Modelo.FirstOrDefault(x =>
                x.idMarca == marca.id && x.nombre.ToLower() == nombreModelo.ToLower());

            if (modelo == null)
            {
                modelo = new Modelo
                {
                    idMarca = marca.id,
                    nombre = nombreModelo,
                    usuarioRegistro = usuario,
                    fechaRegistro = DateTime.Now,
                    estado = 1
                };

                _context.Modelo.Add(modelo);
                _context.SaveChanges();
            }
            else if (modelo.estado != 1)
            {
                modelo.estado = 1;
                modelo.usuarioRegistro = usuario;
                _context.SaveChanges();
            }

            return modelo.id;
        }

        // Calidad y tecnología salen de sus catálogos; marcas y modelos, de los
        // que ya existen. Así no se llenan las tablas de variantes del mismo valor.
        private void PrepararPantalla(PantallaFormViewModel modelo)
        {
            modelo.Calidades = _context.Calidad
                .Select(x => x.nombre)
                .OrderBy(x => x)
                .ToList();

            modelo.Tecnologias = _context.Tecnologia
                .Select(x => x.nombre)
                .OrderBy(x => x)
                .ToList();

            modelo.Marcas = _context.Marca
                .Where(x => x.estado == 1)
                .Select(x => x.nombre)
                .Distinct()
                .OrderBy(x => x)
                .ToList();

            modelo.Modelos = _context.Modelo
                .Where(x => x.estado == 1)
                .Select(x => x.nombre)
                .Distinct()
                .OrderBy(x => x)
                .ToList();
        }


        // ----------------------------- AUXILIARES -----------------------------

        // Texto opcional: se guarda nulo cuando queda vacío, como en el escritorio.
        private static string? Opcional(string? texto)
        {
            return string.IsNullOrWhiteSpace(texto) ? null : texto;
        }

        // Devuelve la sucursal del empleado logueado (para filtrar ventas).
        private int? SucursalDelUsuario()
        {
            if (!int.TryParse(HttpContext.Session.GetString("idEmpleado"), out int idEmpleado))
                return null;

            return _context.Empleado
                .Where(x => x.id == idEmpleado)
                .Select(x => (int?)x.idSucursal)
                .FirstOrDefault();
        }

        // Calcula el total, la página válida y las 13 filas que se muestran.
        private static (List<T> datos, int pagina, int total, int totalPaginas) Paginar<T>(
            IQueryable<T> consulta, int pagina)
        {
            int total = consulta.Count();
            int totalPaginas = Math.Max(1, (int)Math.Ceiling(total / (double)TamanoPagina));
            int actual = Math.Clamp(pagina, 1, totalPaginas);

            List<T> datos = consulta
                .Skip((actual - 1) * TamanoPagina)
                .Take(TamanoPagina)
                .ToList();

            return (datos, actual, total, totalPaginas);
        }

        // Arma el modelo de la vista genérica de listados.
        private ViewResult Lista<T>(
            string titulo,
            string accion,
            string parametro,
            string[] columnas,
            List<string[]> filas,
            (List<T> datos, int pagina, int total, int totalPaginas) pag,
            string? accionEditar = null,
            string? textoNuevo = null,
            string? accionEliminar = null,
            string? accionDetalle = null,
            List<int>? ids = null,
            List<bool>? alertas = null,
            int columnaAlerta = -1,
            string? filtroTexto = null,
            bool filtroActivo = false,
            int filtroTotal = 0,
            List<TarjetaItem>? tarjetas = null,
            string[]? anchos = null,
            string? accionNuevo = null)
        {
            return View("Lista", new TablaViewModel
            {
                Titulo = titulo,
                Accion = accion,
                Parametro = parametro,
                Columnas = columnas,
                Anchos = anchos ?? Array.Empty<string>(),
                Filas = filas,
                Pagina = pag.pagina,
                Total = pag.total,
                TotalPaginas = pag.totalPaginas,
                AccionEditar = accionEditar,
                TextoNuevo = textoNuevo,
                AccionNuevo = accionNuevo ?? accionEditar,
                AccionEliminar = accionEliminar,
                AccionDetalle = accionDetalle,
                Ids = ids ?? new List<int>(),
                Alertas = alertas ?? new List<bool>(),
                ColumnaAlerta = columnaAlerta,
                FiltroTexto = filtroTexto,
                FiltroActivo = filtroActivo,
                FiltroTotal = filtroTotal,
                Tarjetas = tarjetas ?? new List<TarjetaItem>()
            });
        }
    }
}
