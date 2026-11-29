namespace WebOmnicell.Models
{
    /// <summary>Una línea de la factura enviada por correo.</summary>
    public class FacturaCorreoLinea
    {
        public string Sku { get; set; } = string.Empty;
        public string Descripcion { get; set; } = string.Empty;
        public decimal Cantidad { get; set; }
        public decimal PrecioUnitario { get; set; }
        public decimal Subtotal { get; set; }
    }

    /// <summary>
    /// Datos de una venta tal como salen en la factura del correo. Lo llenan la
    /// compra en línea (CarritoController) y la ficha de venta (TablasController);
    /// el formato vive en un solo lugar: Servicios/FacturaCorreoHtml.
    /// </summary>
    public class FacturaCorreo
    {
        public int Id { get; set; }
        public DateTime Fecha { get; set; }
        public string? Cliente { get; set; }
        public string? NitCi { get; set; }
        public string? Sucursal { get; set; }
        public string? TipoPago { get; set; }
        public decimal Total { get; set; }
        public List<FacturaCorreoLinea> Lineas { get; set; } = new List<FacturaCorreoLinea>();
    }
}
