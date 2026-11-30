namespace WebOmnicell.Models
{
    // Datos que muestra la pantalla de error.
    public class ErrorViewModel
    {
        public string? IdSolicitud { get; set; }

        public bool MostrarIdSolicitud => !string.IsNullOrEmpty(IdSolicitud);
    }
}
