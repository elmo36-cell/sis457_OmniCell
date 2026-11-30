using Microsoft.EntityFrameworkCore;
using WebOmnicell.Models;

namespace WebOmnicell.Data
{
    // Acceso a la base LabOmnicell que ya existe (el script no se recrea desde aquí).
    public class LabOmnicellContext : DbContext
    {
        public LabOmnicellContext(DbContextOptions<LabOmnicellContext> options) : base(options)
        {
        }

        public DbSet<Usuario> Usuario => Set<Usuario>();
        public DbSet<Pantalla> Pantalla => Set<Pantalla>();
        public DbSet<Cliente> Cliente => Set<Cliente>();
        public DbSet<Empleado> Empleado => Set<Empleado>();
        public DbSet<Proveedor> Proveedor => Set<Proveedor>();
        public DbSet<Marca> Marca => Set<Marca>();
        public DbSet<Calidad> Calidad => Set<Calidad>();
        public DbSet<Tecnologia> Tecnologia => Set<Tecnologia>();
        public DbSet<Modelo> Modelo => Set<Modelo>();
        public DbSet<Sucursal> Sucursal => Set<Sucursal>();
        public DbSet<Inventario> Inventario => Set<Inventario>();
        public DbSet<Venta> Venta => Set<Venta>();
        public DbSet<VentaDetalle> VentaDetalle => Set<VentaDetalle>();
        public DbSet<Compra> Compra => Set<Compra>();
        public DbSet<CompraDetalle> CompraDetalle => Set<CompraDetalle>();
        public DbSet<Rol> Rol => Set<Rol>();
        public DbSet<Compatibilidad> Compatibilidad => Set<Compatibilidad>();

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            // En el script las columnas son DECIMAL(10,2); sin esto EF usa su
            // precisión por defecto y avisa que podría truncar los valores.
            modelBuilder.Entity<Pantalla>().Property(x => x.precioVenta).HasPrecision(10, 2);
            modelBuilder.Entity<Pantalla>().Property(x => x.stockTotal).HasPrecision(10, 2);
            modelBuilder.Entity<Inventario>().Property(x => x.stockActual).HasPrecision(10, 2);
            modelBuilder.Entity<Inventario>().Property(x => x.stockMinimo).HasPrecision(10, 2);
            modelBuilder.Entity<Venta>().Property(x => x.montoTotal).HasPrecision(10, 2);
            modelBuilder.Entity<Compra>().Property(x => x.costoTotal).HasPrecision(10, 2);

            modelBuilder.Entity<VentaDetalle>().Property(x => x.cantidad).HasPrecision(10, 2);
            modelBuilder.Entity<VentaDetalle>().Property(x => x.precioUnitario).HasPrecision(10, 2);
            modelBuilder.Entity<VentaDetalle>().Property(x => x.subtotal).HasPrecision(10, 2);
            modelBuilder.Entity<CompraDetalle>().Property(x => x.cantidad).HasPrecision(10, 2);
            modelBuilder.Entity<CompraDetalle>().Property(x => x.costoUnitario).HasPrecision(10, 2);
            modelBuilder.Entity<CompraDetalle>().Property(x => x.subtotal).HasPrecision(10, 2);
        }
    }
}
