---
slides:
  title: Instalación de Windows Server y dominio
---

# Windows Server
## Instalación y dominio

Administración de sistemas Windows

---

## Grupo de trabajo o dominio

<img src="imgs/instalacion/p2p-network-vs-server.jpg" style="max-height:300px">

| Grupo de trabajo | Dominio |
|---|---|
| Cada equipo guarda **sus** usuarios | Usuarios **centralizados** en el servidor |
| Alta de usuario en cada equipo | Alta **una vez**, vale en todos |
| Sin control común | Permisos y directivas centralizados |

Note:
Analogía de la comunidad de vecinos: cada piso con su lista de llaves frente a una portería con un único registro.

---

## Servidor, roles y Active Directory

- Un servidor lo es por sus **roles**, no por su hardware
- **Rol**: función principal (AD DS, DNS, DHCP, archivos…)
- **Característica**: complemento (copias de seguridad…)
- **Active Directory**: base de datos de usuarios, equipos, grupos y políticas
- **Controlador de dominio (DC)**: el servidor que la guarda y valida los inicios de sesión

---

## Ediciones y licencias

| | Standard | Datacenter |
|---|---|---|
| Para | Pymes | Mucha virtualización |
| MV Windows Server incluidas | 2 | Ilimitadas |

- **Desktop Experience** (gráfico) o **Server Core** (consola) → **no se puede cambiar** después
- Licencia **por núcleos** + **CAL** por usuario o dispositivo
- Para aprender: **ISO de evaluación**, 180 días

> Cliente del dominio: Windows 11 **Pro**, Enterprise o Education · **Home no se une al dominio**

---

## Preparar la máquina virtual

<img src="imgs/instalacion/vbox_adaptadores.png" style="max-height:400px">

- 4 GB RAM · 2 vCPU · 60 GB dinámico · **EFI** habilitado
- Un adaptador por red: **Internet** + una **red interna** por cada red
- Apuntar la **MAC** de cada adaptador para reconocerlos después

---

## Instalar

<img src="imgs/instalacion/Pantalla-de-instalacion-de-Windows-Server-2025-1.png" style="max-height:330px">

- La edición aparece **dos veces**: elegir la de **Desktop Experience**
- Instalación **personalizada** · contraseña compleja del Administrador
- Después: quitar la ISO, Guest Additions e **instantánea** del estado limpio

Note:
En VirtualBox, Ctrl+Alt+Supr se envía desde Entrada → Teclado.

---

## Configuración básica

- **Nombre** definitivo (máx. 15 caracteres) **antes** de crear el dominio
- **IP fija** en las redes internas · **una sola puerta de enlace**
- Renombrar los adaptadores: `Internet`, `LAN-...`
- **Firewall activado**: solo se habilita la regla de **ping** (ICMPv4)
- **Hora** correcta: Kerberos falla con más de 5 min de diferencia

<img src="imgs/instalacion/config_ipv4.png" style="max-height:300px">

---

## El servidor como router

- Rol **Acceso remoto → Enrutamiento** (RRAS)
- **NAT**: los clientes salen a Internet con la IP del servidor
- Interfaz **pública** = la de Internet · las internas, **privadas**
- Puerta de enlace del cliente = **IP del servidor en su red**

Comprobar desde el cliente: `tracert 8.8.8.8` → primer salto, el servidor

Note:
Error más común: marcar como pública la tarjeta interna.

---

## Discos y RAID

- Los datos van en un **disco aparte** del sistema
- Inicializar (**GPT**) → volumen → formato **NTFS** con etiqueta

| | Idea | Si falla un disco |
|---|---|---|
| RAID 0 | Reparte | Se pierde todo |
| RAID 1 | Copia | Sigue funcionando |
| RAID 5 | Reparte con paridad (mín. 3) | Sigue y reconstruye |

> **RAID no es una copia de seguridad**

---

## Crear el dominio

<img src="imgs/instalacion/instalacion_rol_active_directory.png" style="max-height:350px">

1. Instalar el rol **AD DS**
2. **Promover** a controlador de dominio → **nuevo bosque** (`empresa.lan`, evitar `.local`)
3. Marcar **DNS** · contraseña **DSRM** · reinicio

---

## Después de promover: DNS

- Active Directory **depende del DNS**: casi todos los fallos de dominio son de DNS
- DNS del servidor = **él mismo** · **reenviador** hacia Internet
- Con varias tarjetas: que la de **Internet no se registre** en el DNS

Comprobar: `nslookup empresa.lan` · `dcdiag /q`

---

## Unir un cliente al dominio

1. Red interna correcta · **DNS = IP del controlador**
2. Comprobar: `ping` al servidor y `nslookup` del dominio
3. Nombre del equipo y reinicio
4. `sysdm.cpl` → **Dominio** → credenciales de administrador del dominio

| Escribo | Es la cuenta… |
|---|---|
| `EMPRESA\usuario` | del **dominio** |
| `.\usuario` o `PC01\usuario` | **local** del equipo |

Note:
Demostrar whoami y echo %LOGONSERVER% con una cuenta local y una del dominio.

---

## Documentar

- Se documenta **mientras se trabaja**
- Identificación, hardware, SO, discos, **red**, roles, dominio
- **Diagrama** de red con IP, puerta de enlace y DNS
- Registro de **cambios** e **incidencias**
- **Nunca** contraseñas: solo dónde se guardan

---

## La tarea

- Servidor con **3 tarjetas**: Internet + empresa + aula
- Nombre, IP, **dominio**, **enrutamiento** y **RAID 5**
- 2 clientes (uno por red, mejor **clonado**) unidos al dominio
- Comprobaciones: ping, `nslookup`, `tracert`
- Documentación de la instalación

Note:
Recordar: instantánea antes de cada cambio importante y nombre del servidor antes de promover.
