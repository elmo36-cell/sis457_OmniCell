namespace WebOmnicell.Models
{
    // Un dato del encabezado de un documento (venta o compra).
    public class DatoDetalle
    {
        public string Etiqueta { get; set; } = string.Empty;
        public string Valor { get; set; } = string.Empty;
    }

    // Encabezado y líneas del detalle de una venta o de una compra.
    public class DetalleDocumentoViewModel
    {
        public int Id { get; set; }

        // Solo las ventas se pueden mandar por correo al cliente.
        public bool PermiteCorreo { get; set; }

        public string Titulo { get; set; } = string.Empty;
        public string Subtitulo { get; set; } = string.Empty;
        public string AccionVolver { get; set; } = string.Empty;
        public List<DatoDetalle> Datos { get; set; } = new List<DatoDetalle>();
        public string[] Columnas { get; set; } = Array.Empty<string>();
        public List<string[]> Filas { get; set; } = new List<string[]>();
        public string Total { get; set; } = string.Empty;
        public string TextoTotal { get; set; } = "Total";
    }
}
