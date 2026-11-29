using System.Net;
using System.Net.Mail;

namespace WebOmnicell.Servicios
{
    /// <summary>
    /// Envío del comprobante por correo. Se configura en appsettings con la
    /// sección "Correo" (Host, Puerto, Usuario, Clave, Remitente, Habilitado).
    /// Mientras no esté habilitado, el pedido se registra igual y el comprobante
    /// queda disponible en la web.
    /// </summary>
    public class CorreoServicio
    {
        private readonly IConfiguration _config;
        private readonly ILogger<CorreoServicio> _log;

        public CorreoServicio(IConfiguration config, ILogger<CorreoServicio> log)
        {
            _config = config;
            _log = log;
        }

        public bool Habilitado =>
            _config.GetValue<bool>("Correo:Habilitado") &&
            !string.IsNullOrWhiteSpace(_config["Correo:Host"]) &&
            !string.IsNullOrWhiteSpace(_config["Correo:Remitente"]);

        /// <summary>
        /// Manda el comprobante en HTML. Devuelve false si el correo no está
        /// configurado o si el servidor rechazó el envío; el pedido ya está
        /// guardado, así que nunca se revierte por un fallo de correo.
        /// </summary>
        public bool Enviar(string destino, string asunto, string html)
        {
            if (!Habilitado || string.IsNullOrWhiteSpace(destino))
                return false;

            try
            {
                string host = _config["Correo:Host"]!;
                int puerto = _config.GetValue<int?>("Correo:Puerto") ?? 587;
                string remitente = _config["Correo:Remitente"]!;
                string? usuario = _config["Correo:Usuario"];
                string? clave = _config["Correo:Clave"];

                using var mensaje = new MailMessage(remitente, destino)
                {
                    Subject = asunto,
                    Body = html,
                    IsBodyHtml = true
                };

                using var cliente = new SmtpClient(host, puerto)
                {
                    EnableSsl = _config.GetValue<bool?>("Correo:Ssl") ?? true
                };

                if (!string.IsNullOrWhiteSpace(usuario))
                {
                    cliente.Credentials = new NetworkCredential(usuario, clave);
                }

                cliente.Send(mensaje);
                return true;
            }
            catch (Exception ex)
            {
                // El pedido ya está guardado: solo se deja constancia del fallo.
                _log.LogWarning(ex, "No se pudo enviar el comprobante a {Destino}", destino);
                return false;
            }
        }
    }
}
