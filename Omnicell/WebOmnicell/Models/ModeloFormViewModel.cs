using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    // Datos del formulario web de modelos.
    public class ModeloFormViewModel
    {
        public int? Id { get; set; }

        [Display(Name = "Marca")]
        public int? IdMarca { get; set; }

        [Display(Name = "Modelo")]
        public string? Nombre { get; set; }

        // Marcas activas del desplegable.
        public List<Marca> Marcas { get; set; } = new List<Marca>();
    }
}
