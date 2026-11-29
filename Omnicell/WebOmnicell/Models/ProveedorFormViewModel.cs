using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    /// <summary>
    /// Datos del formulario web de proveedores. La razón social es obligatoria y
    /// única, igual que en ProveedorCln del escritorio.
    /// </summary>
    public class ProveedorFormViewModel
    {
        public int? Id { get; set; }

        [Display(Name = "Razón social")]
        public string? RazonSocial { get; set; }

        [Display(Name = "País")]
        public string? Pais { get; set; }

        [Display(Name = "Persona de contacto")]
        public string? ContactoPersona { get; set; }

        [Display(Name = "Teléfono")]
        public string? Telefono { get; set; }
    }
}
