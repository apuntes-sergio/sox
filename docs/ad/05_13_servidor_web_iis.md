---
title: Servidor web IIS
description: Windows Server. Publicar una intranet con IIS
---

Hasta ahora el servidor ha servido **usuarios, carpetas e impresoras**. Pero un Windows Server también puede publicar **páginas web**: una intranet con noticias de la empresa, un portal con enlaces a las herramientas internas o una aplicación hecha por el equipo de desarrollo.

Para eso existe **IIS** (*Internet Information Services*), el servidor web de Microsoft. Es el equivalente en Windows a Apache o Nginx en Linux. Además, otros roles lo usan por debajo sin que lo veamos: por ejemplo **WSUS** publica las actualizaciones a través de IIS.

En este apartado vamos a montar una **intranet** accesible solo desde la red de la empresa, por nombre (`intranet.techsolutions.lan`) y solo para usuarios del dominio.

| Concepto | Qué es |
|----------|--------|
| **Sitio web** | Conjunto de páginas publicado por IIS, con su carpeta y su configuración |
| **Ruta física** | Carpeta del disco donde están los ficheros del sitio (`C:\inetpub\...`) |
| **Enlace** (*binding*) | Combinación de **protocolo + IP + puerto + nombre de host** por la que responde un sitio |
| **Nombre de host** | Nombre que el navegador escribe en la barra de direcciones; permite tener varios sitios en el mismo puerto 80 |

!!! note "Los nombres de ejemplo"
    Usamos el dominio `techsolutions.lan` del tema de instalación. Sustitúyelo por el tuyo en todos los pasos.

## Instalar el rol

1. *Administrador del servidor → Administrar → **Agregar roles y características***.
2. En **Roles de servidor**, marca **Servidor web (IIS)** y acepta las características que pida.
3. En **Servicios de rol**, despliega **Seguridad** y marca también **Autenticación de Windows** (la usaremos más adelante; no viene marcada por defecto).
4. Instala. No hace falta reiniciar.

<!-- IMG NUEVA: iis_rol_instalacion.png — servicios de rol de IIS con Autenticación de Windows marcada -->

Al instalarse, IIS crea:

- La carpeta **`C:\inetpub\wwwroot`** con una página de bienvenida.
- Un sitio llamado **Default Web Site**, que responde en el **puerto 80**.
- Las reglas del firewall para el tráfico web (**Servicios World Wide Web**), ya habilitadas.

La consola de gestión es el **Administrador de Internet Information Services (IIS)**: *Administrador del servidor → Herramientas*, o `inetmgr` desde Ejecutar.

## Comprobar que funciona

Desde el **cliente** del dominio, abre el navegador y escribe:

| Dirección | Resultado esperado |
|-----------|--------------------|
| `http://<IP interna del servidor>` | Página de bienvenida de IIS |
| `http://<nombre del servidor>` | La misma página: el DNS del dominio ya conoce al servidor |

<!-- IMG NUEVA: iis_pagina_bienvenida.png — página por defecto de IIS vista desde el cliente -->

!!! tip "Comprueba primero en el propio servidor"
    Si desde el cliente no carga, prueba `http://localhost` en el servidor. Si ahí funciona, el problema es de red, DNS o firewall, no de IIS.

## Publicar un sitio propio

No vamos a tocar el sitio por defecto: crearemos uno nuevo para la intranet.

### Preparar la carpeta

1. Crea la carpeta `C:\inetpub\intranet`.
2. Dentro, crea un fichero **`index.html`** con el Bloc de notas (cuidado: que no se guarde como `index.html.txt`):

```html
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <title>Intranet TechSolutions</title>
</head>
<body>
  <h1>Intranet de TechSolutions</h1>
  <p>Bienvenido a la intranet de la empresa.</p>
</body>
</html>
```

!!! tip "Ver las extensiones"
    En el Explorador de archivos activa *Vista → Mostrar → Extensiones de nombre de archivo* para evitar el `.html.txt`.

### Crear el sitio

1. En el Administrador de IIS, clic derecho en **Sitios → Agregar sitio web…**
2. Rellena:

| Campo | Valor |
|-------|-------|
| Nombre del sitio | `Intranet` |
| Ruta de acceso física | `C:\inetpub\intranet` |
| Tipo | `http` |
| Dirección IP | `Todas las no asignadas` |
| Puerto | `80` |
| Nombre de host | `intranet.techsolutions.lan` |

3. Acepta. El sitio aparece en la lista, **iniciado**.

<!-- IMG NUEVA: iis_agregar_sitio.png — ventana "Agregar sitio web" rellenada -->

!!! info "Dos sitios en el mismo puerto 80"
    El sitio por defecto y la intranet usan los dos el puerto 80. IIS los distingue por el **nombre de host** que escribe el navegador:

    - `http://intranet.techsolutions.lan` → sitio **Intranet**.
    - `http://<IP>` o `http://<nombre del servidor>` → **Default Web Site**.

    Por eso un mismo servidor puede alojar muchas webs distintas.

Si intentas abrir ahora `http://intranet.techsolutions.lan` desde el cliente, **no funcionará**: ese nombre todavía no existe en el DNS.

## Acceso por nombre: registro DNS

El DNS del dominio está en el propio controlador de dominio. Hay que darle de alta el nombre `intranet`:

1. *Administrador del servidor → Herramientas → **DNS***.
2. Despliega **Zonas de búsqueda directa → techsolutions.lan**.
3. Clic derecho → **Host nuevo (A o AAAA)…**
4. Nombre: `intranet`. Dirección IP: la **IP interna del servidor**. **Agregar host**.

<!-- IMG NUEVA: dns_host_intranet.png — ventana "Host nuevo" con intranet y la IP del servidor -->

Comprueba desde el cliente:

| Comando o acción | Qué comprueba |
|------------------|---------------|
| `nslookup intranet.techsolutions.lan` | Que el DNS devuelve la IP del servidor |
| `ping intranet.techsolutions.lan` | Que el nombre resuelve y el servidor responde |
| Navegador: `http://intranet.techsolutions.lan` | Que aparece **tu** página, no la de bienvenida de IIS |

!!! note "Registro A o alias (CNAME)"
    También se puede crear un **alias (CNAME)** `intranet` que apunte al nombre del servidor. Ventaja: si el servidor cambia de IP, el alias sigue siendo válido. Para el laboratorio, cualquiera de los dos vale.

## Solo para usuarios del dominio

Ahora mismo cualquiera que llegue al servidor puede ver la intranet: IIS usa **autenticación anónima** por defecto. Vamos a exigir que el usuario sea del dominio y, además, a decidir **qué grupos** pueden entrar.

### Activar la autenticación de Windows

1. En el Administrador de IIS, selecciona el sitio **Intranet**.
2. Doble clic en **Autenticación**.
3. **Autenticación anónima** → clic derecho → **Deshabilitar**.
4. **Autenticación de Windows** → clic derecho → **Habilitar**.

<!-- IMG NUEVA: iis_autenticacion.png — panel de Autenticación con anónima deshabilitada y Windows habilitada -->

!!! warning "Si no aparece «Autenticación de Windows»"
    No se marcó al instalar el rol. Vuelve a *Agregar roles y características → Servidor web (IIS) → Seguridad* y márcala.

### Limitar con permisos NTFS

Con la autenticación de Windows, IIS lee los ficheros **con la identidad del usuario que ha iniciado sesión**. Por tanto, los **permisos NTFS** de la carpeta deciden quién ve la web, igual que en una carpeta compartida (tema de recursos).

En `C:\inetpub\intranet` → *Propiedades → Seguridad → Opciones avanzadas*:

1. **Deshabilitar herencia** → convertir los permisos heredados en explícitos.
2. **Mantén**: `SYSTEM`, `Administradores` e `IIS_IUSRS` (este último lo necesita IIS para funcionar).
3. **Quita** `Usuarios`: incluye a todos los usuarios del dominio.
4. **Añade** el grupo del dominio que deba ver la intranet (por ejemplo, `gEmpleados`) con permiso de **Lectura y ejecución**.

Prueba desde el cliente con un usuario de ese grupo y con otro que no lo sea: el segundo recibirá un error **401 (no autorizado)**.

!!! info "¿Por qué pide usuario y contraseña?"
    Edge y Chrome solo envían las credenciales del usuario **sin preguntar** a los sitios que consideran de la **intranet local**. Un nombre con puntos (`intranet.techsolutions.lan`) lo tratan como Internet y piden credenciales. Hay dos soluciones:

    - Que el usuario las escriba (`TECHSOLUTIONS\usuario`).
    - Añadir el sitio a la zona de **Intranet local** por GPO: *Configuración de equipo → Directivas → Plantillas administrativas → Componentes de Windows → Internet Explorer → Panel de control de Internet → Página Seguridad → **Lista de asignación de sitios a zonas***, con el valor `1` (Intranet). Aunque esté en la rama de Internet Explorer, también la usan Edge y Chrome en Windows.

## La intranet como página de inicio (GPO)

Para cerrar el círculo, hacemos que el navegador de todos los empleados **abra la intranet al arrancar**. Es una directiva de Microsoft Edge, cuyas plantillas hay que tener en el almacén central (ver *Configuración de directivas comunes → Microsoft Edge* en el tema de directivas).

1. Crea una GPO `GPO_Intranet` y vincúlala a la UO de los usuarios.
2. Edita: *Configuración de usuario → Directivas → Plantillas administrativas → Microsoft Edge → Inicio, página principal y página Nueva pestaña*:
    - **Acción que se realizará al iniciar**: *Abrir una lista de direcciones URL*.
    - **Sitios que se abrirán al iniciar el explorador**: `http://intranet.techsolutions.lan`.
3. En el cliente: `gpupdate /force`, cierra sesión y vuelve a entrar.

<!-- IMG NUEVA: gpo_edge_inicio_intranet.png — directiva de Edge con la URL de la intranet -->

!!! note "Los nombres exactos pueden variar"
    Dependen de la versión de las plantillas de Edge. Si no la encuentras, usa *Opciones de filtro* y busca «inicio».

## HTTPS con certificado autofirmado (opcional)

Con `http` las páginas, **y las contraseñas si se piden**, viajan sin cifrar. Para cifrar hace falta **HTTPS**, y para HTTPS hace falta un **certificado**.

1. En el servidor, abre **PowerShell como administrador** y crea un certificado para el nombre de la intranet:

    ```powershell
    New-SelfSignedCertificate -DnsName "intranet.techsolutions.lan" -CertStoreLocation Cert:\LocalMachine\My
    ```

2. En el Administrador de IIS: sitio **Intranet → Enlaces… → Agregar**:
    - Tipo: `https`. Puerto: `443`. Nombre de host: `intranet.techsolutions.lan`.
    - Marca **Requerir indicación de nombre de servidor** (SNI).
    - Certificado SSL: el que acabas de crear.
3. Desde el cliente: `https://intranet.techsolutions.lan`.

<!-- IMG NUEVA: iis_enlace_https.png — ventana de enlace https con el certificado seleccionado -->

El navegador mostrará un aviso de **conexión no segura**. La conexión **sí está cifrada**, pero el certificado lo ha firmado el propio servidor y el navegador **no tiene motivos para confiar en él**. En una empresa se usa una entidad certificadora propia (rol *Servicios de certificados de Active Directory*) o un certificado comprado, y se reparte la confianza a los equipos por GPO.

!!! tip "¿Por qué no usar «Crear certificado autofirmado» de la consola?"
    La opción de la consola de IIS crea el certificado con el **nombre del servidor**, no con `intranet.techsolutions.lan`, y el navegador añadiría un segundo aviso por nombre incorrecto. Con PowerShell elegimos el nombre.

## Errores típicos

| Síntoma | Causa probable | Solución |
|---------|----------------|----------|
| Sale la página de bienvenida de IIS en vez de la intranet | Se ha entrado por IP o el nombre de host del enlace está mal escrito | Entrar por `intranet.techsolutions.lan` y revisar **Enlaces** |
| «No se puede encontrar el servidor» | Falta el registro DNS o el cliente no usa el DNS del dominio | `nslookup`; revisar el registro A y el DNS del cliente |
| Error 403 o «lista de directorios denegada» | El fichero no se llama `index.html` o se guardó como `index.html.txt` | Mostrar extensiones y renombrar |
| Error 401 con un usuario que debería entrar | No pertenece al grupo con permiso NTFS, o no ha cerrado sesión tras añadirlo | Revisar el grupo y volver a iniciar sesión |
| Error 401 para todos | Se quitó `IIS_IUSRS` o no se dio permiso al grupo | Revisar permisos NTFS de la carpeta |
| No aparece «Autenticación de Windows» | Servicio de rol sin instalar | Añadirlo desde *Agregar roles y características* |
| El sitio aparece **detenido** | Otro sitio usa ya el mismo enlace (IP, puerto y nombre) | Cambiar el enlace e iniciar el sitio |
| Funciona en el servidor pero no en el cliente | Firewall o red | Comprobar las reglas *Servicios World Wide Web* y hacer `ping` |

## Lista de comprobación

- [ ] El rol **Servidor web (IIS)** está instalado, con **Autenticación de Windows**.
- [ ] La página por defecto carga desde el cliente por IP y por nombre del servidor.
- [ ] Existe el sitio **Intranet** con su carpeta y el nombre de host `intranet.<dominio>`.
- [ ] El DNS resuelve `intranet.<dominio>` y el navegador muestra tu página.
- [ ] La autenticación anónima está deshabilitada y la de Windows habilitada.
- [ ] Solo el grupo autorizado puede ver la intranet (probado con dos usuarios).
- [ ] *(Opcional)* La GPO abre la intranet al iniciar Edge.
- [ ] *(Opcional)* El sitio responde por `https`.

## Con PowerShell (opcional)

??? note "Para alumnado más avanzado"
    Todo lo anterior se puede hacer desde la consola. **No es necesario para seguir el módulo.**

    | Tarea | Comando |
    |-------|---------|
    | Instalar IIS con autenticación de Windows | `Install-WindowsFeature Web-Server, Web-Windows-Auth -IncludeManagementTools` |
    | Crear la carpeta | `New-Item -Path C:\inetpub\intranet -ItemType Directory` |
    | Crear una página mínima | `Set-Content -Path C:\inetpub\intranet\index.html -Value "<h1>Intranet</h1>"` |
    | Crear el sitio | `New-Website -Name Intranet -PhysicalPath C:\inetpub\intranet -Port 80 -HostHeader intranet.techsolutions.lan` |
    | Ver los sitios y su estado | `Get-Website` |
    | Crear el registro DNS (en el DC) | `Add-DnsServerResourceRecordA -ZoneName techsolutions.lan -Name intranet -IPv4Address <IP del servidor>` |
    | Ver los enlaces del sitio | `Get-WebBinding -Name Intranet` |

    **Preguntas de lectura**

    1. ¿Por qué `New-Website` necesita `-HostHeader` si ya existe otro sitio en el puerto 80?
    2. ¿En qué servidor hay que ejecutar `Add-DnsServerResourceRecordA` si el DNS y la web estuvieran en máquinas distintas?
    3. ¿Qué módulo de PowerShell proporciona `New-Website`? Pista: `Get-Command New-Website`.

## Resumen

- **IIS** es el servidor web de Windows Server: se instala como rol y se gestiona con el **Administrador de IIS**.
- Un **sitio** tiene una **carpeta** y uno o varios **enlaces**; el **nombre de host** permite varios sitios en el mismo puerto.
- Para entrar por nombre hace falta un **registro en el DNS** del dominio.
- Con **autenticación de Windows** y **permisos NTFS**, la intranet queda limitada a los usuarios y grupos del dominio que decidamos.
- Una **GPO** puede llevar la intranet a todos los navegadores, y un **certificado** permite servirla por **HTTPS**.
