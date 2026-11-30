namespace WebOmnicell.Seguridad
{
    // Una opción del menú superior (un listado del controlador Tablas).
    public class MenuOpcion
    {
        public string Accion { get; set; } = string.Empty;
        public string Nombre { get; set; } = string.Empty;
        public string Icono { get; set; } = string.Empty;
        public bool Activo { get; set; }
    }

    // Un grupo de módulos del menú superior.
    public class MenuGrupo
    {
        public string Clave { get; set; } = string.Empty;
        public string Nombre { get; set; } = string.Empty;
        public string Icono { get; set; } = string.Empty;
        public string Tono { get; set; } = string.Empty;
        public List<MenuOpcion> Opciones { get; set; } = new List<MenuOpcion>();
        public bool Activo { get; set; }
    }

    // Arma el menú superior con los módulos y permisos del panel.
    public static class Menu
    {
        // Acciones que corresponden a una opción del menú: al abrir el formulario de
        // alta o edición, la opción del listado sigue marcada.
        private static readonly Dictionary<string, string> Listado = new Dictionary<string, string>
        {
            { "Cliente", "Clientes" },
            { "GuardarCliente", "Clientes" },
            { "EliminarCliente", "Clientes" },
            { "Empleado", "Empleados" },
            { "GuardarEmpleado", "Empleados" },
            { "EliminarEmpleado", "Empleados" },
            { "Proveedor", "Proveedores" },
            { "GuardarProveedor", "Proveedores" },
            { "EliminarProveedor", "Proveedores" },
            { "Usuario", "Usuarios" },
            { "GuardarUsuario", "Usuarios" },
            { "EliminarUsuario", "Usuarios" },
            { "Pantalla", "Pantallas" },
            { "GuardarPantalla", "Pantallas" },
            { "EliminarPantalla", "Pantallas" },
            { "Marca", "Marcas" },
            { "GuardarMarca", "Marcas" },
            { "EliminarMarca", "Marcas" },
            { "Modelo", "Modelos" },
            { "GuardarModelo", "Modelos" },
            { "EliminarModelo", "Modelos" },
            { "DetalleVenta", "Ventas" },
            { "Venta", "Ventas" },
            { "GuardarVenta", "Ventas" },
            { "DetalleCompra", "Compras" },
            { "Compra", "Compras" },
            { "GuardarCompra", "Compras" },
            { "InventarioMinimo", "Inventario" }
        };

        public static List<MenuGrupo> Construir(int rol, string? accion)
        {
            bool esAdmin = rol == Acceso.Administrador;

            string actual = accion ?? string.Empty;

            if (Listado.ContainsKey(actual))
                actual = Listado[actual];

            var grupos = new List<MenuGrupo>
            {
                new MenuGrupo
                {
                    Clave = "operacion",
                    Nombre = "Operación diaria",
                    Icono = "bi-grid-1x2",
                    Tono = "tone-blue",
                    Opciones = new List<MenuOpcion>
                    {
                        new MenuOpcion { Accion = "Ventas", Nombre = "Ventas", Icono = "bi-receipt" },
                        new MenuOpcion { Accion = "Clientes", Nombre = "Clientes", Icono = "bi-people" }
                    }
                }
            };

            if (esAdmin)
            {
                grupos.Add(new MenuGrupo
                {
                    Clave = "catalogo",
                    Nombre = "Catálogo e inventario",
                    Icono = "bi-phone",
                    Tono = "tone-green",
                    Opciones = new List<MenuOpcion>
                    {
                        new MenuOpcion { Accion = "Pantallas", Nombre = "Pantallas", Icono = "bi-phone" },
                        new MenuOpcion { Accion = "Inventario", Nombre = "Inventario", Icono = "bi-box-seam" },
                        new MenuOpcion { Accion = "Marcas", Nombre = "Marcas", Icono = "bi-award" },
                        new MenuOpcion { Accion = "Modelos", Nombre = "Modelos", Icono = "bi-phone-vibrate" }
                    }
                });

                grupos.Add(new MenuGrupo
                {
                    Clave = "administracion",
                    Nombre = "Administración",
                    Icono = "bi-sliders",
                    Tono = "tone-purple",
                    Opciones = new List<MenuOpcion>
                    {
                        new MenuOpcion { Accion = "Compras", Nombre = "Compras", Icono = "bi-bag-check" },
                        new MenuOpcion { Accion = "Proveedores", Nombre = "Proveedores", Icono = "bi-truck" },
                        new MenuOpcion { Accion = "Empleados", Nombre = "Empleados", Icono = "bi-person-badge" },
                        new MenuOpcion { Accion = "Usuarios", Nombre = "Usuarios", Icono = "bi-shield-lock" },
                        new MenuOpcion { Accion = "Sucursales", Nombre = "Sucursales", Icono = "bi-geo-alt" },
                        new MenuOpcion { Accion = "Roles", Nombre = "Roles", Icono = "bi-person-gear" }
                    }
                });
            }

            // Marca la opción de la página actual y su grupo. Si no hay ninguna
            // (catálogo o pantallas sueltas), el primer grupo queda abierto para que
            // las opciones se vean siempre.
            MenuGrupo? grupoActual = null;

            foreach (MenuGrupo grupo in grupos)
            {
                foreach (MenuOpcion opcion in grupo.Opciones)
                {
                    if (string.Equals(opcion.Accion, actual, StringComparison.OrdinalIgnoreCase))
                    {
                        opcion.Activo = true;
                        grupoActual = grupo;
                    }
                }
            }

            (grupoActual ?? grupos[0]).Activo = true;

            return grupos;
        }
    }
}
