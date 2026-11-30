using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace WebOmnicell.Models
{
    // Tabla Tecnologia del script ddl_dml_labomnicell.sql: el id es la clave.
    [Table("Tecnologia")]
    public class Tecnologia
    {
        [Key]
        public int id { get; set; }

        public string nombre { get; set; } = string.Empty;
    }
}
