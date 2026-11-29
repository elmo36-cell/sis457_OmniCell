using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    /// <summary>
    /// Datos del formulario web de marcas. El nombre es obligatorio y no se repite
    /// entre las marcas activas.
    /// </summary>
    public class MarcaFormViewModel
    {
        public int? Id { get; set; }

        [Display(Name = "Marca")]
        public string? Nombre { get; set; }
    }
}
