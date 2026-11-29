using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    /// <summary>
    /// Datos del formulario web de pantallas. Es el alta y la edición que el
    /// escritorio solo tenía a medias (registrarConCompatibilidad y eliminar):
    /// aquí se pueden corregir descripción, calidad, tecnología y precio.
    /// El stock no se toca desde este formulario (lo maneja Inventario).
    /// </summary>
    public class PantallaFormViewModel
    {
        public int? Id { get; set; }

        [Display(Name = "SKU")]
        public string? Sku { get; set; }

        [Display(Name = "Descripción")]
        public string? Descripcion { get; set; }

        [Display(Name = "Calidad")]
        public string? Calidad { get; set; }

        [Display(Name = "Tecnología")]
        public string? Tecnologia { get; set; }

        // Se captura como texto y se convierte con cultura invariante: el input
        // number del navegador manda siempre el punto decimal.
        [Display(Name = "Precio de venta (Bs)")]
        public string? PrecioVenta { get; set; }

        // Marca y modelo van juntos: se guardan en Compatibilidad y son los que
        // usan los filtros del catálogo público.
        [Display(Name = "Marca")]
        public string? Marca { get; set; }

        [Display(Name = "Modelo")]
        public string? Modelo { get; set; }

        // Solo se muestra al editar: el stock total lo mueven ventas y compras.
        public decimal StockTotal { get; set; }

        // Valores que ya existen en la base, para sugerir en los campos.
        public List<string> Calidades { get; set; } = new List<string>();
        public List<string> Tecnologias { get; set; } = new List<string>();
        public List<string> Marcas { get; set; } = new List<string>();
        public List<string> Modelos { get; set; } = new List<string>();
    }
}
