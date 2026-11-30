using CadOmnicell;
using System.Collections.Generic;
using System.Linq;

namespace ClnOmnicell
{
    // Catálogos de calidad: la lista sale de la base, no se escribe a mano.
    public class CatalogoCln
    {
        public static List<string> calidades()
        {
            using (var context = new LabOmnicellEntities())
            {
                return context.Calidad.OrderBy(x => x.nombre).Select(x => x.nombre).ToList();
            }
        }

        // Devuelve el id de la calidad elegida; 0 si no existe.
        public static int idCalidad(string nombre)
        {
            using (var context = new LabOmnicellEntities())
            {
                return context.Calidad
                    .Where(x => x.nombre == nombre)
                    .Select(x => x.id)
                    .FirstOrDefault();
            }
        }

        // Tecnologías del catálogo: LCD, OLED y Plastic OLED.
        public static List<string> tecnologias()
        {
            using (var context = new LabOmnicellEntities())
            {
                return context.Tecnologia.OrderBy(x => x.nombre).Select(x => x.nombre).ToList();
            }
        }

        // Devuelve el id de la tecnología elegida; null si no existe o no se eligió.
        public static int? idTecnologia(string nombre)
        {
            if (string.IsNullOrWhiteSpace(nombre))
                return null;

            using (var context = new LabOmnicellEntities())
            {
                return context.Tecnologia
                    .Where(x => x.nombre == nombre)
                    .Select(x => (int?)x.id)
                    .FirstOrDefault();
            }
        }
    }
}