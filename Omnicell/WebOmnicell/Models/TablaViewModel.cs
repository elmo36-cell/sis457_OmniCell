namespace WebOmnicell.Models
{
    /// <summary>
    /// Datos que necesitan las vistas de listado: columnas, filas ya formateadas
    /// y la información de paginación (13 filas por página).
    /// </summary>
    public class TablaViewModel
    {
        public string Titulo { get; set; } = string.Empty;
        public string Accion { get; set; } = string.Empty;
        public string[] Columnas { get; set; } = Array.Empty<string>();

        // Ancho fijo por columna ("44px", "90px"…). Vacío = ancho automático.
        public string[] Anchos { get; set; } = Array.Empty<string>();
        public List<string[]> Filas { get; set; } = new List<string[]>();
        public string Parametro { get; set; } = string.Empty;
        public int Pagina { get; set; } = 1;
        public int TotalPaginas { get; set; } = 1;
        public int Total { get; set; }

        // Cuando el módulo permite editar, la vista agrega la columna de acciones
        // y el botón para crear un registro nuevo. Con AccionEliminar se muestra
        // además el botón de baja junto a Editar; con AccionDetalle, el de detalle.
        public string? AccionEditar { get; set; }
        public string? AccionEliminar { get; set; }
        public string? AccionDetalle { get; set; }
        public string? TextoNuevo { get; set; }
        public List<int> Ids { get; set; } = new List<int>();

        // Filas marcadas con alerta (en Inventario: stockActual <= stockMinimo).
        // La vista resalta la fila y agrega la etiqueta en la columna indicada.
        public List<bool> Alertas { get; set; } = new List<bool>();
        public int ColumnaAlerta { get; set; } = -1;

        // Filtro opcional del módulo, con la cantidad de registros en alerta.
        public string? FiltroTexto { get; set; }
        public bool FiltroActivo { get; set; }
        public int FiltroTotal { get; set; }

        // Módulos con pocos registros (Sucursales, Roles) se dibujan como tarjetas
        // de tres por fila en lugar de una tabla con columnas medio vacías.
        public List<TarjetaItem> Tarjetas { get; set; } = new List<TarjetaItem>();
        public bool ModoTarjetas => Tarjetas.Count > 0;
    }

    /// <summary>
    /// Un registro mostrado como tarjeta: título, descripción corta, datos
    /// secundarios con su icono, una etiqueta y las acciones del módulo.
    /// </summary>
    public class TarjetaItem
    {
        public int Id { get; set; }
        public string Titulo { get; set; } = string.Empty;
        public string? Descripcion { get; set; }
        public string Icono { get; set; } = "bi-collection";
        public List<DatoTarjeta> Datos { get; set; } = new List<DatoTarjeta>();
        public string? Etiqueta { get; set; }
    }

    /// <summary>Línea de dato secundario de una tarjeta (icono + texto).</summary>
    public class DatoTarjeta
    {
        public string Icono { get; set; } = "bi-dot";
        public string Texto { get; set; } = string.Empty;
    }
}
