using System.Text;
using WebOmnicell.Models;

namespace WebOmnicell.Servicios
{
    /// <summary>
    /// HTML de la factura que se manda por correo. Un solo formato para el pedido
    /// de la web y para la ficha de venta: cambiar la factura es cambiar este archivo.
    /// La tabla es simple a propósito, para que se vea en cualquier cliente de correo.
    /// </summary>
    public static class FacturaCorreoHtml
    {
        public static string Generar(FacturaCorreo factura)
        {
            var html = new StringBuilder();

            html.Append("<div style=\"font-family:Segoe UI,Arial,sans-serif;color:#0f172a\">");
            html.Append("<h2 style=\"margin:0 0 4px\">OmniCell</h2>");
            html.Append($"<p style=\"margin:0 0 16px;color:#64748b\">Factura de la venta #{factura.Id} · {factura.Fecha:dd/MM/yyyy HH:mm}</p>");
            html.Append($"<p style=\"margin:0 0 4px\"><strong>Cliente:</strong> {factura.Cliente}</p>");
            html.Append($"<p style=\"margin:0 0 4px\"><strong>CI/NIT:</strong> {factura.NitCi}</p>");
            html.Append($"<p style=\"margin:0 0 4px\"><strong>Sucursal:</strong> {factura.Sucursal}</p>");
            html.Append($"<p style=\"margin:0 0 16px\"><strong>Pago:</strong> {factura.TipoPago}</p>");
            html.Append("<table cellpadding=\"8\" cellspacing=\"0\" style=\"border-collapse:collapse;width:100%;font-size:13px\">");
            html.Append("<tr style=\"background:#f1f5f9;text-align:left\"><th>SKU</th><th>Producto</th><th>Cant.</th><th>Precio</th><th>Subtotal</th></tr>");

            foreach (var linea in factura.Lineas)
            {
                html.Append("<tr>");
                html.Append($"<td style=\"border-top:1px solid #e2e8f0\">{linea.Sku}</td>");
                html.Append($"<td style=\"border-top:1px solid #e2e8f0\">{linea.Descripcion}</td>");
                html.Append($"<td style=\"border-top:1px solid #e2e8f0\">{linea.Cantidad:0.##}</td>");
                html.Append($"<td style=\"border-top:1px solid #e2e8f0\">Bs {linea.PrecioUnitario:N2}</td>");
                html.Append($"<td style=\"border-top:1px solid #e2e8f0\">Bs {linea.Subtotal:N2}</td>");
                html.Append("</tr>");
            }

            html.Append("</table>");
            html.Append($"<p style=\"font-size:18px;margin:16px 0 0\"><strong>Total: Bs {factura.Total:N2}</strong></p>");
            html.Append("<p style=\"color:#64748b;font-size:12px\">Gracias por su compra. Conserve esta factura.</p>");
            html.Append("</div>");

            return html.ToString();
        }
    }
}
