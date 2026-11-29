using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    /// <summary>
    /// Datos del formulario web de usuarios. Reproduce las reglas de UsuarioCln:
    /// el nombre de usuario no se repite, el rol y el empleado son obligatorios y
    /// la clave solo se cambia cuando se escribe una nueva.
    /// </summary>
    public class UsuarioFormViewModel
    {
        public int? Id { get; set; }

        [Display(Name = "Empleado")]
        public int? IdEmpleado { get; set; }

        [Display(Name = "Rol")]
        public int? IdRol { get; set; }

        [Display(Name = "Nombre de usuario")]
        public string? NombreUsuario { get; set; }

        [Display(Name = "Contraseña")]
        public string? Clave { get; set; }

        // Empleados activos y roles activos para los desplegables.
        public List<Empleado> Empleados { get; set; } = new List<Empleado>();
        public List<Rol> Roles { get; set; } = new List<Rol>();

        // Si el usuario editado es el que tiene la sesión abierta, la vista oculta
        // la baja: el sistema quedaría sin acceso si se desactiva a sí mismo.
        public bool EsUsuarioActual { get; set; }
    }
}
