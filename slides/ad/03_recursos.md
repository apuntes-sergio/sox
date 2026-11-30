---
slides:
  title: Recursos compartidos y permisos
---

# Recursos compartidos
## Permisos, carpetas e impresoras

Administración de sistemas Windows

---

## Derechos y permisos

- **Derecho**: acción sobre el **sistema** (iniciar sesión, apagar, hacer copias…)
- **Permiso**: acceso a un **objeto** concreto (carpeta, archivo, impresora)
- Cada objeto tiene su **lista de control de acceso (ACL)**

Note:
Ejemplo: Operadores de copia de seguridad pueden copiar archivos sin tener permiso sobre ellos, porque tienen el derecho.

---

## NTFS y SMB

<img src="imgs/recursos/ntfs_vs_smb.png" style="max-height:300px">

| | NTFS | SMB (compartir) |
|---|---|---|
| Se aplica | **Siempre** (local y red) | Solo **por red** |
| Sobre | Carpetas y archivos | Carpetas compartidas |

Por red se aplican **los dos** y gana **el más restrictivo**

---

## Permisos NTFS

| Permiso | Permite |
|---|---|
| **Control total** | Todo, también cambiar permisos y propietario |
| **Modificar** | Leer, escribir y borrar |
| **Lectura y ejecución** | Ver y ejecutar |
| **Escritura** | Crear sin necesidad de ver |

Y por debajo, los **permisos especiales** (*Opciones avanzadas*)

---

## Herencia

<img src="imgs/recursos/permisos_ntfs_opciones_avanzadas.png" style="max-height:300px">

- Lo que se pone en una carpeta **se hereda** hacia abajo
- **Deshabilitar herencia** → convertir en explícitos o quitarlos
- Se puede aplicar solo a *esta carpeta*, a *subcarpetas y archivos*…

---

## ¿Quién gana?

1. **Denegar** explícito
2. **Permitir** explícito
3. **Denegar** heredado
4. **Permitir** heredado

- Los permisos de los grupos **se suman**
- No tener permiso **no es** lo mismo que denegarlo → **Denegar**, con cuidado

Note:
Ejemplo: un Permitir puesto en una subcarpeta gana a un Denegar heredado de la carpeta superior.

---

## Compartir una carpeta

<img src="imgs/recursos/smb_compartir_2.png" style="max-height:280px">

- **Uso compartido avanzado** → solo toca SMB (recomendado)
- SMB: **Leer** · **Cambiar** · **Control total**
- Práctica habitual: SMB amplio y el detalle en **NTFS**
- Nombre acabado en **`$`** → recurso **oculto**

---

## El servidor de archivos

- **Servicios de archivos y almacenamiento** en el Administrador del servidor
- **FSRM**: cuotas por carpeta, filtrado de archivos, informes
- **Espacios de almacenamiento**: agrupar discos con resiliencia
- **iSCSI**: discos por la red

---

## Impresoras en red

- **Servidor de impresión**: una sola cola, gestión centralizada
- Impresora de red: puerto **TCP/IP** con su IP
- Permisos: **Imprimir** · **Administrar documentos** · **Administrar impresoras**

> Desde *PrintNightmare*, la primera conexión de un cliente pide **administrador** para instalar el controlador

---

## Configuración avanzada de impresoras

<img src="imgs/recursos/grupos_impresion.png" style="max-height:260px">

- **Agrupación** (*pooling*): una cola, varias impresoras iguales → sale por la libre
- **Horario**: *Disponible desde… hasta…*
- **Prioridad** (1–99): dos impresoras lógicas sobre la misma física, con permisos distintos

---

## La tarea

- Carpetas `Empresa`, `Publico`, `Aula` y `Software` en `AdminRed`
- Permisos **SMB** y **NTFS**, con **ruptura de herencia** donde haga falta
- `Entregas`: escribir **sin ver** lo de los demás
- Carpetas personales: solo el propietario y los administradores
- Impresoras: **agrupación**, **horario** y **prioridad** para jefes

Note:
Recordar: capturas de permisos desde Opciones avanzadas de seguridad y comprobación desde el cliente con cada usuario.
