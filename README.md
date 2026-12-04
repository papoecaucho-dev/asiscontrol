# Plantilla Web — Java Web MVC + SQL Server + SweetAlert2

Plantilla base para crear aplicaciones web con **Servlets + JSP** (sin frameworks), pensada
para ser fácil de leer y fácil de copiar cuando se necesite un módulo nuevo.

## Requisitos

- JDK 21 o superior (el proyecto compila con `--release 21`).
- SQL Server 2019+ (probado con SQL Server 2025 Developer), con el motor escuchando en
  `localhost:1433` y autenticación mixta habilitada.
- `sqlcmd` disponible en la línea de comandos (para ejecutar el script de base de datos).
- IntelliJ IDEA con un servidor Tomcat 10.1.x configurado (Servlet 6.0). No hace falta tener
  Maven instalado: el proyecto trae su propio `mvnw.cmd`.

## 1. Crear la base de datos

Ejecuta el script `database/DB_AssisControl.sql` con `sqlcmd`. Se puede correr varias veces sin
error: crea la base, el login de aplicación, las tablas y el usuario inicial solo si no existen.

```powershell
sqlcmd -S localhost,1433 -E -C -i database\DB_AssisControl.sql
```

- `-E` usa tu usuario de Windows para conectarte (necesitas permisos de administrador del
  servidor la primera vez, porque el script crea un login nuevo).
- `-C` confía en el certificado del servidor (necesario si SQL Server usa un certificado
  autofirmado).

El script también crea un login **`plantilla_app`** con permisos acotados a la base
`DB_AssisControl`, por si más adelante quieres dejar de usar `sa` (ver nota de seguridad abajo).

## 2. Configurar la conexión

`Conexion.java` se conecta por defecto a `localhost:1433`, base `DB_AssisControl`, con el login
**`plantilla_app` / `Plantilla#2025`** que crea el script del paso 1. Si corriste el script, no
hay que cambiar nada.

Para usar otros datos, define las variables de entorno `DB_HOST`, `DB_PORT`, `DB_NAME`,
`DB_USER`, `DB_PASSWORD` (o ponlas en un archivo `db.env` y apunta a él con la variable
`DB_ENV_FILE`). El archivo `.env` de la raíz es solo para Docker: apunta a
`host.docker.internal` y no sirve para ejecutar desde IntelliJ.

Para crear/actualizar todas las tablas del sistema (incluye estudiante, persona, recurso y
registro_acceso), usa `-f 65001` para que las tildes se guarden bien:

```powershell
sqlcmd -S localhost,1433 -E -C -f 65001 -i database\DB_AssisControl.sql
```

> **Nota de seguridad:** `sa` es el superusuario de SQL Server, con acceso a todo el servidor
> (no solo a `DB_AssisControl`), y la contraseña queda escrita en el código fuente. Es una
> simplificación intencional para que sea fácil de leer en un contexto de aprendizaje; en un
> proyecto real conviene usar un login acotado (como `plantilla_app`) y sacar las credenciales
> a un archivo de configuración fuera del control de versiones.

## 3. Ejecutar el proyecto en IntelliJ

1. Abre el proyecto y espera a que Maven descargue las dependencias.
2. Verifica que el artifact **"Plantillaweb:war exploded"** esté asociado a tu configuración
   de Tomcat 10.1 (Run/Debug Configurations → Tomcat Server → Deployment).
3. Pulsa ▶. IntelliJ compila, despliega el `war exploded` y abre el navegador.
4. Entra a `http://localhost:8080/Plantillaweb/` (redirige a `/login`).

**Usuario inicial:** `73423141` / `admin123` (rol Administrador). Los estudiantes entran con su DNI / `admin123`.

> **Importante:** la carpeta `.idea/` de este proyecto **no se comparte entre máquinas** (está
> en `.gitignore`). Guarda rutas absolutas y artifacts ligados a la computadora donde se abrió
> por última vez; si se copia tal cual a otra máquina (o a la de otro alumno), IntelliJ hereda
> módulos y artifacts corruptos. Si te pasaron la carpeta del proyecto con un `.idea/` ya
> incluido, bórralo completo antes de abrir el proyecto y déjalo abrir desde cero con `pom.xml`.

### Problema común: "deployment source 'Plantillaweb:war exploded' is not valid"

Pasa cuando abres el proyecto en una máquina nueva (por ejemplo, te pasaron la carpeta) y la
configuración de Tomcat quedó apuntando a un artifact que IntelliJ todavía no generó. Se
arregla en un minuto:

1. Click derecho sobre `pom.xml` → **Maven → Reload Project** (o el ícono de recarga del panel
   de Maven). Con esto IntelliJ vuelve a detectar el módulo y genera el artifact
   "Plantillaweb:war exploded" automáticamente.
2. **Run → Edit Configurations** → tu configuración de Tomcat → pestaña **Deployment**. Si el
   artifact aparece en rojo o la lista está vacía, quítalo y agrégalo de nuevo con
   **+ → Artifact → Plantillaweb:war exploded** (ya debería estar disponible tras el paso 1).
3. Si todavía no aparece: **File → Project Structure** (`Ctrl+Alt+Shift+S`) → **Artifacts** →
   **+ → Web Application: Exploded** → **Web App Maven project** → elige el módulo `Plantillaweb`.

### Problema común: "Cannot build artifact ... because it is included into a circular dependency"

El mensaje completo menciona dos artifacts que se referencian entre sí, por ejemplo
`Maven : com.example : Plantillaweb.war [exploded]` y `Plantillaweb:war exploded`. La causa
casi siempre es que el módulo terminó con **dos facets web activos a la vez** (uno normal
"Web" y otro "Web App Maven"), y cada uno genera su propio artifact duplicado:

1. **File → Project Structure** (`Ctrl+Alt+Shift+S`) → **Facets**. Si ves tanto **Web** (ej.
   "Web (Plantillaweb)") como **Web App** ("Web App Maven : com.example:..."), selecciona el
   facet **Web** simple (NO el "Web App Maven") y bórralo con el botón `-`. Debe quedar
   únicamente el facet "Web App Maven".
2. Ve a **Artifacts** (mismo panel) y borra cualquier artifact que **no** tenga el prefijo
   "Maven :" (ej. `Plantillaweb:war`, `Plantillaweb:war exploded`) — son los duplicados que
   generaba el facet que acabas de quitar. Deja solo los que dicen
   "Maven : com.example : Plantillaweb.war [archive]/[exploded]".
3. Aplica los cambios y repite el paso de la sección anterior para reasignar el artifact
   correcto en **Run → Edit Configurations → Deployment**.
4. Si el botón **`+`** de la pestaña Deployment no ofrece la opción **"Artifact..."** (solo
   "External Source..."), es un problema de caché de IntelliJ: usa **File → Invalidate
   Caches... → Invalidate and Restart** y vuelve a intentarlo. Como alternativa rápida mientras
   tanto, puedes usar **+ → External Source...** y seleccionar directamente la carpeta
   `target/Plantillaweb-1.0-SNAPSHOT` (ahí es donde Maven deja el `.war` explotado).

## Estructura del proyecto

```
database/DB_AssisControl.sql        Script de base de datos (idempotente)
src/main/java/.../config         Acceso a datos: abre la conexión JDBC a SQL Server
src/main/java/.../model          POJOs: una clase por tabla, solo datos
src/main/java/.../dao            Todo el SQL vive aquí (PreparedStatement, nunca texto concatenado)
src/main/java/.../controller     Un Servlet por módulo (login, dashboard, usuarios, perfil)
src/main/java/.../filter         AuthFilter (sesión/permisos) y CsrfFilter (token anti-CSRF)
src/main/java/.../util           Password (BCrypt) y Flash (mensajes de sesión para SweetAlert2)
src/main/webapp/assets           CSS/JS propios + librerías vendorizadas (Bootstrap, SweetAlert2...)
src/main/webapp/WEB-INF/views    Todo el HTML/JSP. Nada de HTML fuera de WEB-INF.
```

## Receta: crear un módulo nuevo en 6 pasos

Para copiar el patrón de "usuarios" y crear, por ejemplo, un módulo de "productos":

1. **Tabla**: agrega la tabla al script SQL (o a uno nuevo), con `id_producto INT IDENTITY PK`
   y las columnas que necesites. Ejecútala con `sqlcmd`.
2. **Model**: crea `model/Producto.java` — un POJO con campos en camelCase, constructor vacío
   y getters/setters. Copia `Usuario.java` como base.
3. **DAO**: crea `dao/ProductoDAO.java` — copia `UsuarioDAO.java` y adapta el SQL. Todo con
   `PreparedStatement` y `?`, nunca texto concatenado. Incluye `listar`, `contar`,
   `obtenerPorId`, `insertar`, `actualizar`, `eliminar` (baja lógica con `estado = 0`).
4. **Servlet**: crea `controller/ProductoServlet.java` — copia `UsuarioServlet.java`. GET solo
   muestra la lista, POST solo modifica (`accion=guardar`/`eliminar`) y siempre termina con
   `Flash` + `sendRedirect`. Si falla la validación de `guardar`, en vez de redirigir se vuelve
   a mostrar la lista con `abrirModal = true` para que el modal se reabra con lo ya escrito.
5. **Vista**: crea `WEB-INF/views/productos/lista.jsp` — copia `usuarios/lista.jsp`. Ahí va
   TODO: la tabla, el botón "Nuevo" y el modal único de crear/editar (no hay una página de
   formulario aparte). El botón "Editar" lleva sus datos en atributos `data-<nombreDelCampo>`
   (ej. `data-nombres="..."`) y `app.js` los copia solos a los `<input name="...">` del modal
   que tengan el mismo nombre — no hace falta escribir JS por campo. Recuerda:
   `head.jspf` + `menu.jspf` + tu contenido + `scripts.jspf`, y siempre escapar la salida con
   `<c:out>` o `fn:escapeXml`.
6. **Menú**: agrega el enlace nuevo en `WEB-INF/views/layout/menu.jspf` (y, si el módulo debe
   ser solo para administradores, envuélvelo en el mismo `<c:if test="${sessionScope.usuario.administrador}">`
   que usa "Usuarios").

Si el nuevo servlet debe ser accesible solo por administradores, agrega su ruta al `if` de
`AuthFilter.java` igual que se hizo con `/usuarios`.

## Reglas de oro de esta plantilla

- **SQL solo en el DAO**, siempre con `PreparedStatement` y `?`. Nunca se concatena un valor
  del usuario dentro de una consulta.
- **HTML solo dentro de `WEB-INF/views`**. Los servlets nunca escriben HTML; solo preparan
  datos y hacen `forward`/`redirect`.
- **Toda salida se escapa** con `<c:out>` o `${fn:escapeXml(...)}`. Nunca se imprime un dato
  del usuario directamente dentro de un `<script>`.
- **Post/Redirect/Get**: todo POST que modifica datos termina con `Flash.exito/error` +
  `response.sendRedirect(...)`, nunca con un `forward` (salvo cuando la validación falla y se
  necesita devolver el formulario con los datos ya escritos).
- **Los datos de conexión viven en `Conexion.java`** (constantes `HOST`/`DATABASE`/`USER`/
  `PASSWORD`). Es una simplificación deliberada para esta plantilla de aprendizaje; en
  producción esas claves no deberían quedar escritas en el código fuente.

## Qué no se pudo verificar automáticamente

Este proyecto se compiló y probó por línea de comandos (Maven + `sqlcmd`), pero no se pudo
levantar Tomcat 10.1 desde este entorno para hacer clic manual en el navegador. Antes de darlo
por terminado, prueba en IntelliJ:

1. Iniciar sesión con `73423141` / `admin123`.
2. Crear, editar y eliminar un usuario desde `/usuarios` (verifica las validaciones y que no
   te deja eliminar tu propio usuario).
3. Cambiar tu contraseña desde `/perfil` y volver a iniciar sesión con la nueva.
4. Cerrar sesión y confirmar que `/dashboard` y `/usuarios` redirigen a `/login`.
5. Iniciar sesión con un usuario con rol "Usuario" y confirmar que no puede entrar a `/usuarios`.

## Docker: SQL Server independiente para InstitutoAsistencia

Este modo usa un contenedor SQL Server Developer propio, separado del contenedor de VetCare.
La base se publica solo en esta PC por `localhost,1434`; la web queda en `http://localhost:8085/AssisControl/`.
El volumen `assiscontrol-sql-data` conserva los datos cuando se detienen los contenedores.

1. Copia `.env.instituto.example` como `.env.instituto`.
2. En `.env.instituto`, cambia `MSSQL_SA_PASSWORD` por una contraseña nueva y fuerte.
3. Lee los términos de Microsoft SQL Server Developer. Cambia `ACCEPT_EULA=N` a `ACCEPT_EULA=Y` solo si aceptas esos términos.
4. Desde la carpeta del proyecto, ejecuta:

   ```powershell
   docker compose --env-file .env.instituto up --build -d
   ```

El servicio de inicialización carga `database/DB_AssisControl.sql` solo si la base propia no está inicializada; en las siguientes ejecuciones conserva sus datos. La cuenta web inicial es `73423141` / `admin123`.

Para detener los servicios sin borrar la base:

```powershell
docker compose --env-file .env.instituto down
```
