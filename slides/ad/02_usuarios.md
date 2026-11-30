---
slides:
  title: Usuarios, grupos y perfiles
---

# Active Directory
## Usuarios, grupos y perfiles

Administración de sistemas Windows

---

## Objetos del directorio

- **Usuarios**, **grupos**, **equipos**, **unidades organizativas**…
- Cada objeto tiene **atributos** y un identificador único (**SID**)
- Se nombran como una ruta: `CN=ana,OU=Ventas,DC=empresa,DC=lan`

Herramienta principal: **Usuarios y equipos de Active Directory** (`dsa.msc`)

<img src="imgs/usuarios/usuarios_equipos_AD.png" style="max-height:280px">

---

## Contenedores y unidades organizativas

- Por defecto: *Builtin*, *Computers*, *Users* → **contenedores**
- *Domain Controllers* → la única **UO** que viene creada
- Las **UO** las creamos nosotros, normalmente por departamento

> A un contenedor **no se le puede vincular una GPO** → usuarios y equipos a **UO**

Note:
Las UO también sirven para delegar la administración (Delegar control).

---

## Cuentas de usuario

| Cuenta local | Cuenta de dominio |
|---|---|
| Solo en su equipo | En **cualquier** equipo del dominio |
| La valida el propio equipo | La valida el **controlador** |

- **Plantillas**: cuenta deshabilitada que se **copia** para crear otras iguales
- **Deshabilitar** antes que borrar: al borrar se pierde el SID y sus permisos

---

## Restricciones de la cuenta

Pestaña **Cuenta**:

- **Horas de inicio de sesión** → solo impiden **entrar**; si ya está dentro, sigue
- **Iniciar sesión en…** → equipos concretos
- Caducidad de la cuenta · bloqueo · cambio de contraseña

Note:
Las horas se marcan en una cuadrícula semanal. Los equipos se indican por su nombre.

---

## Grupos

- **Seguridad** (permisos) o **distribución** (correo)
- Ámbitos:
    - **Global**: agrupa usuarios por función (`gVentas`)
    - **Local de dominio**: recibe los permisos de un recurso
    - **Universal**: para varios dominios

Predeterminados: *Administradores del dominio*, *Usuarios del dominio*…

---

## Estrategia AGDLP

<img src="imgs/usuarios/AGDLP.png" style="max-height:330px">

**A**ccounts → **G**lobal → **D**omain **L**ocal → **P**ermissions

Usuarios en grupos globales, globales dentro de locales de dominio, y los permisos solo a los locales de dominio

---

## Perfiles de usuario

| Perfil | Dónde está | Cambios |
|---|---|---|
| **Local** | En cada equipo (`C:\Users`) | Solo en ese equipo |
| **Móvil** | En el **servidor** | Le siguen a cualquier equipo |
| **Obligatorio** | En el servidor | **No se guardan** (`NTUSER.MAN`) |
| **Temporal** | Cuando falla el de red | Se pierden al salir |

---

## Perfil móvil

<img src="imgs/usuarios/ruta_perfil.png" style="max-height:300px">

- Carpeta **compartida** en el servidor, en el disco de datos
- Ruta del perfil: `\\SRV\Perfiles\%USERNAME%`
- Windows añade la versión: **`.V6`** en Windows 10/11
- Se copia al **entrar** y se guarda al **salir**

---

## Perfil obligatorio

- Un perfil base que **nunca guarda cambios**
- Se convierte renombrando `NTUSER.DAT` → **`NTUSER.MAN`**
- Puede ser **compartido** por todo un grupo (aulas, puestos públicos)
- En AD: ruta **sin** `.V6`

Note:
Demo: entrar con un alumno, cambiar el fondo, salir y volver a entrar.

---

## Carpeta personal

<img src="imgs/usuarios/carpeta_particular.png" style="max-height:260px">

- Pestaña **Perfil → Carpeta particular → Conectar** una letra (`Z:`)
- Ruta: `\\SRV\CarpPersonales\%USERNAME%`
- La crea el **administrador** al configurarla (el perfil la crea el usuario al entrar)

---

## La tarea

- Usuarios de la empresa y del aula, organizados en **UO** y **grupos**
- **Perfil móvil** y **carpeta personal** en `Z:` para todos
- Alumnos: **perfil obligatorio**, solo en equipos del aula
- Turnos de mañana y tarde con **horario** de inicio de sesión
- Carpeta `AdminRed` con `Perfiles` y `CarpPersonales`

Note:
Recordar el sufijo con el número de PC en los nombres.
