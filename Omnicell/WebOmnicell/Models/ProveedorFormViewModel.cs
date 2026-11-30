using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    // Datos del formulario web de proveedores.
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
