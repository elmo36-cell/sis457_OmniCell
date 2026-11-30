using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    // Datos del formulario web de marcas.
    public class MarcaFormViewModel
    {
        public int? Id { get; set; }

        [Display(Name = "Marca")]
        public string? Nombre { get; set; }
    }
}
