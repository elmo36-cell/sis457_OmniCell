using System.ComponentModel.DataAnnotations.Schema;

namespace WebOmnicell.Models
{
    /// <summary>
    /// Tabla VentaDetalle del script ddl_dml_labomnicell.sql: las líneas de cada venta.
    /// </summary>
    [Table("VentaDetalle")]
    public class VentaDetalle
    {
        public int id { get; set; }
        public int idVenta { get; set; }
        public int idPantalla { get; set; }
        public decimal cantidad { get; set; }
        public decimal precioUnitario { get; set; }
        public decimal subtotal { get; set; }
        public string? observacionGarantia { get; set; }
        public string? usuarioRegistro { get; set; }
        public DateTime fechaRegistro { get; set; }
        public short estado { get; set; }
    }
}
