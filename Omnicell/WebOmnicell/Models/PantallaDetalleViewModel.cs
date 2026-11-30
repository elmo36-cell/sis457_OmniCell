namespace WebOmnicell.Models
{
    // Datos de la ficha de un producto: la pantalla, su foto, si hay disponibilidad y los modelos compatibles.
    public class PantallaDetalleViewModel
    {
        public Pantalla Pantalla { get; set; } = null!;
        public string? Imagen { get; set; }
        public bool Disponible { get; set; }
        public List<string> ModelosCompatibles { get; set; } = new List<string>();
    }
}
