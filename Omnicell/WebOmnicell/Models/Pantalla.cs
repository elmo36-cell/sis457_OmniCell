using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WebOmnicell.Models
{
    [Table("Pantalla")]
    public class Pantalla
    {
        public int id { get; set; }
        public string sku { get; set; } = string.Empty;
        public string descripcion { get; set; } = string.Empty;
        public int idCalidad { get; set; }
        public int? idTecnologia { get; set; }
        public decimal precioVenta { get; set; }
        public decimal stockTotal { get; set; }
        public string usuarioRegistro { get; set; } = string.Empty;
        public DateTime fechaRegistro { get; set; }
        public short estado { get; set; }

        [ForeignKey("idCalidad")]
        public Calidad? Calidad { get; set; }

        [ForeignKey("idTecnologia")]
        public Tecnologia? Tecnologia { get; set; }
    }
}