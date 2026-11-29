using System.ComponentModel.DataAnnotations;

namespace WebOmnicell.Models
{
    /// <summary>
    /// Datos de la página de pago: lo que el cliente escribe, la sucursal donde
    /// retira y el resumen del carrito que confirma.
    /// </summary>
    public class CheckoutViewModel
    {
        [Required(ErrorMessage = "Escribe tu CI o NIT.")]
        [RegularExpression("^[0-9]{5,15}$", ErrorMessage = "El CI/NIT se escribe solo con números (5 a 15 dígitos).")]
        [Display(Name = "CI / NIT")]
        public string NitCi { get; set; } = string.Empty;

        [Required(ErrorMessage = "Escribe tus nombres.")]
        [StringLength(30, ErrorMessage = "Máximo 30 caracteres.")]
        [Display(Name = "Nombres")]
        public string Nombres { get; set; } = string.Empty;

        [Required(ErrorMessage = "Escribe tu primer apellido.")]
        [StringLength(30, ErrorMessage = "Máximo 30 caracteres.")]
        [Display(Name = "Primer apellido")]
        public string PrimerApellido { get; set; } = string.Empty;

        [StringLength(30, ErrorMessage = "Máximo 30 caracteres.")]
        [Display(Name = "Segundo apellido")]
        public string? SegundoApellido { get; set; }

        [StringLength(60, ErrorMessage = "Máximo 60 caracteres.")]
        [Display(Name = "Razón social (opcional)")]
        public string? RazonSocial { get; set; }

        [Required(ErrorMessage = "Escribe un teléfono de contacto.")]
        [StringLength(20, ErrorMessage = "Máximo 20 caracteres.")]
        [Display(Name = "Teléfono")]
        public string Telefono { get; set; } = string.Empty;

        [StringLength(60, ErrorMessage = "Máximo 60 caracteres.")]
        [Display(Name = "Dirección")]
        public string? Direccion { get; set; }

        [EmailAddress(ErrorMessage = "El correo no tiene un formato válido.")]
        [StringLength(80, ErrorMessage = "Máximo 80 caracteres.")]
        [Display(Name = "Correo para el comprobante")]
        public string? Correo { get; set; }

        [Required(ErrorMessage = "Elige un tipo de pago.")]
        [Display(Name = "Tipo de pago")]
        public string TipoPago { get; set; } = string.Empty;

        [Required(ErrorMessage = "Elige la sucursal donde retiras.")]
        [Display(Name = "Sucursal de retiro")]
        public int IdSucursal { get; set; }

        // Resultado de "Consultar" el CI/NIT: BusquedaHecha distingue "no se consultó"
        // de "no existe", y ClienteNombre trae el nombre enmascarado si ya es cliente.
        public bool BusquedaHecha { get; set; }
        public string? ClienteNombre { get; set; }

        // Resumen del carrito y opciones que llena el controlador.
        public List<CarritoLinea> Lineas { get; set; } = new List<CarritoLinea>();
        public List<Sucursal> Sucursales { get; set; } = new List<Sucursal>();
        public List<string> TiposPago { get; set; } = new List<string>();

        public int Unidades => Lineas.Sum(x => x.Cantidad);
        public decimal Total => Lineas.Sum(x => x.Subtotal);
    }

    /// <summary>
    /// Resultado del alta del pedido: el número de venta y si el comprobante
    /// salió por correo (falso si el correo no está configurado o falló).
    /// </summary>
    public class ComprobanteViewModel
    {
        public Venta Venta { get; set; } = null!;
        public Cliente? Cliente { get; set; }
        public Sucursal? Sucursal { get; set; }
        public Empleado? Empleado { get; set; }
        public List<ComprobanteLinea> Lineas { get; set; } = new List<ComprobanteLinea>();

        public decimal Total => Lineas.Sum(x => x.Subtotal);
        public string? CorreoEnviado { get; set; }
        public bool EnvioFallido { get; set; }
    }

    /// <summary>Una línea impresa del comprobante.</summary>
    public class ComprobanteLinea
    {
        public string Sku { get; set; } = string.Empty;
        public string Descripcion { get; set; } = string.Empty;
        public string Calidad { get; set; } = string.Empty;
        public decimal Cantidad { get; set; }
        public decimal PrecioUnitario { get; set; }

        public decimal Subtotal => Cantidad * PrecioUnitario;
    }
}
