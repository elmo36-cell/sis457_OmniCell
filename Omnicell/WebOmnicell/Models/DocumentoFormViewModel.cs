using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    // Una línea del carrito de una venta: pantalla y cantidad.
    public class VentaLineaForm
    {
        public int IdPantalla { get; set; }
        public decimal Cantidad { get; set; }
    }

    // Una línea del carrito de una compra: pantalla, cantidad y costo unitario.
    public class CompraLineaForm
    {
        public int IdPantalla { get; set; }
        public decimal Cantidad { get; set; }
        public decimal CostoUnitario { get; set; }
    }

    // Producto que se puede agregar a un documento desde el panel.
    public class ProductoDocumento
    {
        public int Id { get; set; }
        public string Sku { get; set; } = string.Empty;
        public string Descripcion { get; set; } = string.Empty;
        public string Calidad { get; set; } = string.Empty;
        public decimal Precio { get; set; }
        public decimal Stock { get; set; }
    }

    // Formulario de una venta nueva (cabecera + carrito).
    public class VentaFormViewModel
    {
        // Opcional: si no se elige cliente, la venta queda a nombre de "Consumidor Final".
        [Display(Name = "Cliente")]
        public int? IdCliente { get; set; }

        [Display(Name = "Tipo de pago")]
        public string? TipoPago { get; set; }

        public List<VentaLineaForm> Lineas { get; set; } = new List<VentaLineaForm>();

        // Datos de apoyo del formulario: no se envían desde el navegador.
        public string Empleado { get; set; } = string.Empty;
        public string Sucursal { get; set; } = string.Empty;
        public List<Cliente> Clientes { get; set; } = new List<Cliente>();
        public List<string> TiposPago { get; set; } = new List<string>();
        public List<ProductoDocumento> Productos { get; set; } = new List<ProductoDocumento>();
    }

    // Formulario de una compra nueva (cabecera + carrito).
    public class CompraFormViewModel
    {
        [Display(Name = "Proveedor")]
        public int? IdProveedor { get; set; }

        [Display(Name = "Factura")]
        public string? Factura { get; set; }

        public List<CompraLineaForm> Lineas { get; set; } = new List<CompraLineaForm>();

        public string Empleado { get; set; } = string.Empty;
        public string Sucursal { get; set; } = string.Empty;
        public List<Proveedor> Proveedores { get; set; } = new List<Proveedor>();
        public List<ProductoDocumento> Productos { get; set; } = new List<ProductoDocumento>();
    }
}
