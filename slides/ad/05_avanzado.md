---
slides:
  title: Windows Server más allá de AD
---

# Windows Server
## Más allá de Active Directory

Administración de sistemas Windows

---

## Lo que ya tenemos

- Servidor instalado, enrutando y con **dominio**
- Usuarios, grupos, UO y perfiles
- Carpetas e impresoras compartidas con permisos
- Directivas de grupo

**Ahora:** otros servicios que un servidor Windows ofrece a la red

Note:
Recordar que todo se monta sobre el mismo proyecto. Cada servicio es un rol o una característica que se añade desde "Agregar roles y características".

---

## Mapa del tema

| Bloque | Servicios |
|---|---|
| **Recursos** | Carpetas ocultas · Cuotas de disco |
| **Red** | DHCP · Servidor web (IIS) |
| **Acceso remoto** | Escritorio remoto · VPN · RSAT / Windows Admin Center |
| **Continuidad** | Copias de seguridad · Controlador adicional |
| **Despliegue** | WSUS · WDS |
| **Operación** | Monitorización · Servicios |

---

## Carpetas compartidas ocultas

- Nombre del recurso terminado en **`$`** → `Confidencial$`
- **No aparece** al explorar la red…
- …pero se entra escribiendo la ruta: `\\SRV\Confidencial$`
- Ocultar **no es proteger**: los **permisos** siguen mandando

Windows ya crea algunas: `C$`, `ADMIN$`, `IPC$`

Note:
Demo: compartir una carpeta con $ y acceder desde el cliente escribiendo la ruta UNC.

---

## Cuotas de disco

Limitar cuánto espacio usa cada usuario

| | **Cuota de volumen** | **Cuota FSRM** |
|---|---|---|
| Dónde | Propiedades del disco → *Cuota* | Rol *Administrador de recursos del servidor de archivos* |
| Se aplica a | Cada **usuario** en todo el volumen | Una **carpeta** concreta |
| Al superar el aviso | Registra un **evento** | Evento, correo, informe… |

> La cuota cuenta los ficheros por **propietario**: quien los copia, los paga

Note:
Insistir: el nivel de advertencia no muestra un mensaje al usuario; se ve en el Visor de eventos. Al llegar al límite, el usuario recibe "espacio insuficiente".

---

## Servidor DHCP

Reparte automáticamente **IP, máscara, puerta de enlace y DNS**

- **Ámbito**: rango de IP que reparte en una red (uno por red)
- **Exclusiones**: IP del rango que no se reparten
- **Reservas**: siempre la misma IP para una MAC concreta
- **Concesión**: la IP se presta por un tiempo y se renueva

---

## DHCP en un dominio

- Hay que **autorizarlo** en Active Directory → si no, **no reparte**
- Opciones clave: **003** puerta de enlace · **006** DNS (el DC) · **015** nombre de dominio
- Comprobar en el cliente: `ipconfig /release` · `ipconfig /renew` · `ipconfig /all`

> ⚠️ Nunca dos servidores DHCP en la misma red

Note:
Relacionar con la IP 169.254.x.x vista en el tema 01: es lo que sale cuando no llega el DHCP.

---

## Servidor web: IIS

**Internet Information Services**: el servidor web de Windows

- Publicar una **intranet**: `http://intranet.empresa.lan`
- Se apoya en lo que ya sabemos:
    - **DNS** → registro para el nombre
    - **Permisos NTFS** y **grupos** → quién puede verla
- Otros servicios lo usan por debajo (WSUS, Windows Admin Center…)

Note:
Demo: instalar el rol, cambiar la página por defecto y crear el registro DNS.

---

## Escritorio remoto (RDP)

Controlar el servidor **sin estar delante**

- Se activa en *Servidor local → Escritorio remoto*
- Cliente: **Conexión a Escritorio remoto** (`mstsc`)
- Puerto **3389** · solo **2 sesiones** de administración a la vez

> ⚠️ Nunca publicar RDP directamente a Internet → entrar por **VPN**

Note:
En un DC, un usuario normal necesita además el derecho de inicio de sesión por Escritorio remoto (Default Domain Controllers Policy). Los administradores entran sin más.

---

## VPN

Conectarse a la red de la empresa **desde fuera**, por un túnel cifrado

- Rol **Acceso remoto** → **Enrutamiento y acceso remoto (RRAS)**, el mismo que ya hace de router
- El usuario necesita **permiso de acceso a la red** (pestaña *Marcado*)

| Protocolo | Seguridad |
|---|---|
| PPTP | ❌ Inseguro, obsoleto |
| L2TP/IPsec | ⚠️ Correcto con clave o certificado |
| SSTP · IKEv2 | ✅ Recomendados (certificado) |

Note:
Para probarla, el cliente tiene que estar en la red externa del servidor; si está en la interna, ya estaba "dentro".

---

## RSAT y Windows Admin Center

Administrar el servidor **desde otro equipo**

- **RSAT**: las consolas del servidor (Usuarios y equipos de AD, DNS, DHCP, GPO…) instaladas en un **cliente** Windows Pro
    - *Configuración → Sistema → Características opcionales*
- **Windows Admin Center**: administración **por navegador**
    - Rendimiento, servicios, eventos, actualizaciones, archivos…
    - Se instala en un servidor **miembro** o en un cliente, no en un DC

---

## Copias de seguridad

**Copias de seguridad de Windows Server** (consola gráfica o `wbadmin`)

- Copia **completa**, de **volúmenes** o de **carpetas** concretas
- **Programada** o puntual
- Destino: **disco dedicado** (lo formatea y lo oculta), volumen o carpeta de red
- **Recuperar**: archivos, carpetas, volúmenes o el sistema completo

> Una instantánea de la MV **no es** una copia de seguridad · Regla **3-2-1**

Note:
3-2-1: tres copias, en dos soportes distintos, una fuera de la oficina.

---

## Controlador de dominio adicional

Un segundo DC con **el mismo dominio**

- Si cae uno, el otro sigue validando usuarios
- **Replicación**: un cambio en cualquiera de los dos llega al otro
- En AD **no hay DC principal y secundario**: todos pueden escribir (*multimaestro*)
- Requisitos: también **DNS** y **Catálogo global**, y los clientes con **los dos DNS**

Comprobar: `repadmin /replsummary` · `dcdiag`

Note:
Pregunta para clase: si creo un usuario en el segundo DC, ¿aparece en el primero? Sí, en los dos sentidos.

---

## WSUS

**Windows Server Update Services**: el servidor descarga las actualizaciones **una vez** y las reparte a los clientes

- El administrador **aprueba** qué se instala y en qué equipos
- Los clientes se apuntan al WSUS con una **directiva de grupo**
- Primera sincronización: **horas** y **mucho disco** → limitar productos, clasificaciones e idioma

> Microsoft lo mantiene, pero ya no lo desarrolla (en desuso)

---

## WDS

**Windows Deployment Services**: instalar Windows **por red**

- El cliente arranca por red (**PXE**) y descarga el instalador del servidor
- Imagen de **arranque** + imagen de **instalación**
- Útil para instalar muchos equipos iguales

> ⚠️ La imagen de arranque de Windows 11 no funciona con WDS

---

## Monitorización y servicios

Saber **qué está pasando** en el servidor

- **Administrador de tareas** y **Monitor de recursos**: uso actual de CPU, RAM, disco y red
- **Monitor de rendimiento**: contadores y gráficas a lo largo del tiempo
- **Visor de eventos**: errores, avisos y auditoría
- **Servicios** (`services.msc`): iniciar, detener, tipo de inicio y qué hacer si fallan

---

## La tarea

Sobre nuestro proyecto:

1. Carpetas ocultas · 2. Cuotas · 3. DHCP · 4. Escritorio remoto
5. VPN · 6. Intranet IIS · 7. Copias · 8. Controlador adicional

**Opcional** (uno): WSUS · WDS · RSAT / Windows Admin Center

Los apuntes del tema son **de consulta** para cada punto

Note:
Recordar el aviso de RAM para el controlador adicional: apagar el cliente y dar 2-3 GB a cada servidor.
