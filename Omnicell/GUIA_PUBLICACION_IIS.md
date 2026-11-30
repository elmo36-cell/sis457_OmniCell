# Publicar WebOmnicell en IIS — pasos directos

Sitio: **Omnicell** · carpeta `C:\inetpub\wwwroot\Omnicell` · puerto **8080**

| Ruta | Qué es |
| --- | --- |
| `D:\SIS457\sis457_OmniCell\Omnicell\WebOmnicell` | El proyecto (aquí se ejecuta `dotnet publish`) |
| `C:\inetpub\wwwroot\Omnicell` | Donde queda el sitio publicado (lo que sirve IIS) |
| `C:\Windows\System32\inetsrv\appcmd.exe` | Comando de IIS |
| `C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\` | `DATA\` y `Backup\` de SQL Server |

Abre **una consola como administrador** (clic derecho en *Símbolo del sistema* → *Ejecutar como administrador*).
Todos los comandos van en esa consola; cada paso dice en qué carpeta estás.

---

## 1. Instalar el Hosting Bundle

**Carpeta:** cualquiera.
**Haz esto:** descarga e instala (siguiente, siguiente, instalar):
<https://dotnet.microsoft.com/download/dotnet/10.0> → **Windows Hosting Bundle** (`dotnet-hosting-10.0.x-win-x64.exe`).

**Sirve para:** sin esto IIS no puede ejecutar .NET 10 y el sitio da error `500.30`.

---

## 2. Reiniciar IIS y comprobar el módulo

**Carpeta:** cualquiera (consola admin).
**Pega esto:**

```cmd
net stop was /y
net start w3svc
dir "C:\Program Files\IIS\Asp.Net Core Module\V2\aspnetcorev2.dll"
```

**Sirve para:** que IIS cargue el módulo nuevo. El `dir` debe mostrar el archivo (si dice "no se encuentra", el paso 1 no quedó instalado).

---

## 3. Crear el archivo de configuración de producción

**Carpeta:** `D:\SIS457\sis457_OmniCell\Omnicell\WebOmnicell`

**Haz esto:** crea un archivo nuevo llamado **`appsettings.Production.json`** (Bloc de notas → *Guardar como* → tipo *Todos los archivos*, nombre con `.json`) y pega:

```json
{
  "ConnectionStrings": {
    "LabOmnicell": "Server=localhost;Database=LabOmnicellWeb;User Id=usromnicell;Password=123456;TrustServerCertificate=True;MultipleActiveResultSets=True"
  }
}
```

**Sirve para:** que el sitio publicado use el SQL Server del servicio (`localhost`) en vez de LocalDB, que IIS no puede abrir. No toques `appsettings.json`: ese es para `dotnet run`.

---

## 4. Preparar la base de datos

**Carpeta:** cualquiera (los `sqlcmd` no dependen de la carpeta).

**4.1 Respaldo de la base buena (LocalDB):**

```cmd
mkdir C:\OmnicellTemp
sqlcmd -S "(localdb)\MSSQLLocalDB" -C -E -Q "BACKUP DATABASE LabOmnicell TO DISK='C:\OmnicellTemp\LabOmnicell.bak' WITH INIT"
```

**Sirve para:** sacar una copia del esquema nuevo (el que tiene `Calidad`).

**4.2 Copiar el respaldo donde lo lee SQL Server:**

```cmd
copy "C:\OmnicellTemp\LabOmnicell.bak" "C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\Backup\"
```

**Sirve para:** el servicio de SQL Server no puede leer `C:\OmnicellTemp`.

**4.3 Restaurar como `LabOmnicellWeb`:**

```cmd
sqlcmd -S localhost -C -E -Q "RESTORE DATABASE LabOmnicellWeb FROM DISK='C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\Backup\LabOmnicell.bak' WITH MOVE 'LabOmnicell' TO 'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\DATA\LabOmnicellWeb.mdf', MOVE 'LabOmnicell_log' TO 'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\DATA\LabOmnicellWeb_log.ldf'"
```

**Sirve para:** tener la base con el esquema correcto en `localhost`, sin tocar la que ya existe.

**4.4 Reconectar el usuario y comprobar:**

```cmd
sqlcmd -S localhost -C -E -d LabOmnicellWeb -Q "ALTER USER usromnicell WITH LOGIN = usromnicell"
sqlcmd -S localhost -C -E -d LabOmnicellWeb -Q "SET NOCOUNT ON; SELECT OBJECT_ID('dbo.Calidad') AS Calidad, COL_LENGTH('dbo.Pantalla','idCalidad') AS idCalidad"
```

**Sirve para:** dar permiso al usuario de la app. Los dos números deben salir **distintos de NULL**.

---

## 5. Publicar

**Carpeta:** `D:\SIS457\sis457_OmniCell\Omnicell\WebOmnicell`

**Pega esto:**

```cmd
mkdir C:\inetpub\wwwroot\Omnicell
cd /d D:\SIS457\sis457_OmniCell\Omnicell\WebOmnicell
dotnet publish -c Release -o C:\inetpub\wwwroot\Omnicell
dir C:\inetpub\wwwroot\Omnicell
```

**Sirve para:** compilar y copiar el sitio a `C:\inetpub\wwwroot\Omnicell`. El `dir` debe mostrar `WebOmnicell.dll`, `web.config` y `wwwroot`.

---

## 6. Dar permisos a la carpeta publicada

**Carpeta:** cualquiera (consola admin).

```cmd
icacls "C:\inetpub\wwwroot\Omnicell" /grant "IIS_IUSRS:(OI)(CI)RX" /T
icacls "C:\inetpub\wwwroot\Omnicell" /grant "IIS APPPOOL\Omnicell:(OI)(CI)RX" /T
```

**Sirve para:** que IIS pueda leer los archivos del sitio.

---

## 7. Crear el grupo de aplicaciones y el sitio

**Carpeta:** cualquiera (consola admin).

```cmd
%windir%\system32\inetsrv\appcmd add apppool /name:"Omnicell" /managedRuntimeVersion:"" /managedPipelineMode:"Integrated"
%windir%\system32\inetsrv\appcmd add site /name:"Omnicell" /physicalPath:"C:\inetpub\wwwroot\Omnicell" /bindings:"http/*:8080:"
%windir%\system32\inetsrv\appcmd set app /app.name:"Omnicell/" /applicationPool:"Omnicell"
%windir%\system32\inetsrv\appcmd set apppool "Omnicell" /processModel.loadUserProfile:true
%windir%\system32\inetsrv\appcmd start apppool /apppool.name:"Omnicell"
%windir%\system32\inetsrv\appcmd start site /site.name:"Omnicell"
```

**Sirve para:** crear el sitio en el puerto **8080** (el 80 lo ocupa *Default Web Site*) con **Sin código administrado** y canalización integrada.

Si prefieres la interfaz: `inetmgr` → *Grupos de aplicaciones* → `Omnicell` → *Sin código administrado*, *Integrado*; *Sitios* → *Agregar sitio web* → `Omnicell`, ruta `C:\inetpub\wwwroot\Omnicell`, puerto `8080`.

---

## 8. Probar

**Carpeta:** cualquiera.

```cmd
curl -I http://localhost:8080
```

Y abre en el navegador `http://localhost:8080`.

**Sirve para:** comprobar que responde. Debe verse el **catálogo con fotos**. Prueba también: agregar al carrito, cambiar cantidad (se guarda sola), `/Account/IniciarSesion`, *Ventas → Nueva venta*.

---

## 9. Actualizar cuando cambies el código

**Carpeta:** `D:\SIS457\sis457_OmniCell\Omnicell\WebOmnicell`

```cmd
%windir%\system32\inetsrv\appcmd stop site /site.name:"Omnicell"
cd /d D:\SIS457\sis457_OmniCell\Omnicell\WebOmnicell
dotnet publish -c Release -o C:\inetpub\wwwroot\Omnicell
%windir%\system32\inetsrv\appcmd start site /site.name:"Omnicell"
```

**Sirve para:** reemplazar los archivos sin que IIS los tenga tomados. (Reiniciar todo IIS con `net stop was /y` solo cuando instales/actualices el Hosting Bundle.)

---

## 10. Si algo falla

**Carpeta:** `C:\inetpub\wwwroot\Omnicell`

```cmd
cd /d C:\inetpub\wwwroot\Omnicell
set ASPNETCORE_ENVIRONMENT=Production
set ASPNETCORE_URLS=http://localhost:8090
dotnet .\WebOmnicell.dll
```

**Sirve para:** ver el error completo de la app sin IIS de por medio (`Ctrl+C` para salir).

| Error | Qué revisar |
| --- | --- |
| `500.30` / `500.31` | Falta el Hosting Bundle (paso 1) |
| `502.5` | La app se cae al arrancar: cadena de conexión (paso 3) o base (paso 4) |
| `500.19` | `web.config` o módulo no registrado |
| `certificate chain` | Falta `TrustServerCertificate=True` |
| `Cannot open database` | Base `LabOmnicellWeb` no existe o el usuario no tiene permiso (paso 4.4) |

Para ver el log de arranque: edita **`C:\inetpub\wwwroot\Omnicell\web.config`**, cambia `stdoutLogEnabled="false"` por `"true"`, crea la carpeta y dale permiso:

```cmd
mkdir C:\inetpub\wwwroot\Omnicell\logs
icacls "C:\inetpub\wwwroot\Omnicell\logs" /grant "IIS APPPOOL\Omnicell:(OI)(CI)M"
```

El detalle queda en `C:\inetpub\wwwroot\Omnicell\logs\stdout_*.log`. (El publish sobrescribe `web.config`: si republicas, vuelve a activarlo.)

---

## Opcional: mostrar el sitio en la red local sin IIS

**Carpeta:** `D:\SIS457\sis457_OmniCell\Omnicell\WebOmnicell`

```cmd
dotnet run --urls "http://0.0.0.0:5000"
```

Abre `http://<tu-ip>:5000` desde otro equipo (Windows pedirá permiso de firewall). Es para demos, no para producción.
