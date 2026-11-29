using System.ComponentModel.DataAnnotations.Schema;

namespace WebOmnicell.Models
{
    /// <summary>
    /// Tabla CompraDetalle del script ddl_dml_labomnicell.sql: las líneas de cada compra.
    /// </summary>
    [Table("CompraDetalle")]
    public class CompraDetalle
    {
        public int id { get; set; }
        public int idCompra { get; set; }
        public int idPantalla { get; set; }
        public decimal cantidad { get; set; }
        public decimal costoUnitario { get; set; }
        public decimal subtotal { get; set; }
        public string? usuarioRegistro { get; set; }
        public DateTime fechaRegistro { get; set; }
        public short estado { get; set; }
    }
}
