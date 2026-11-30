using System.ComponentModel.DataAnnotations.Schema;

namespace WebOmnicell.Models
{
    // Tabla Compatibilidad: qué modelos de celular aceptan cada pantalla.
    [Table("Compatibilidad")]
    public class Compatibilidad
    {
        public int id { get; set; }
        public int idPantalla { get; set; }
        public int idModelo { get; set; }
        public string? usuarioRegistro { get; set; }
        public DateTime fechaRegistro { get; set; }
        public short estado { get; set; }
    }
}
