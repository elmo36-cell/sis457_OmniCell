using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    /// <summary>
    /// Datos del formulario web de empleados. Reproduce las reglas de EmpleadoCln
    /// del escritorio: el CI identifica al empleado y no se repite, la sucursal es
    /// obligatoria y el celular se guarda solo con números.
    /// </summary>
    public class EmpleadoFormViewModel
    {
        public int? Id { get; set; }

        [Display(Name = "Nombres")]
        public string? Nombres { get; set; }

        [Display(Name = "Primer apellido")]
        public string? PrimerApellido { get; set; }

        [Display(Name = "Segundo apellido")]
        public string? SegundoApellido { get; set; }

        [Display(Name = "CI")]
        public string? Ci { get; set; }

        // Se captura como texto para validar dígito por dígito y convertir después;
        // así no depende de la cultura del servidor.
        [Display(Name = "Celular")]
        public string? Celular { get; set; }

        [Display(Name = "Dirección")]
        public string? Direccion { get; set; }

        [Display(Name = "Cargo")]
        public string? Cargo { get; set; }

        [Display(Name = "Sucursal")]
        public int? IdSucursal { get; set; }

        // Sucursales activas para el desplegable.
        public List<Sucursal> Sucursales { get; set; } = new List<Sucursal>();
    }
}
