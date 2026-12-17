---
title: Gestión de almacenamiento con LVM
description: Redes híbridas. Linux Server e integración básica con Windows. Volúmenes físicos, grupos y volúmenes lógicos con LVM
---

## Qué es LVM y por qué usarlo

**LVM** (Logical Volume Manager) es un sistema de gestión de almacenamiento que añade una capa de abstracción entre los discos físicos y el sistema de archivos. Esta abstracción nos proporciona una flexibilidad extraordinaria que no existe con las particiones tradicionales.


### Comparación: Particiones tradicionales vs LVM

<figure markdown="span" align="center">
  ![](./imgs/lvm/lvm-LogialVolumeManager.png){ width="60%" }
</figure>


**Con particiones tradicionales**:

Cuando creamos una partición, definimos su tamaño de forma fija en el disco. Si esa partición se queda sin espacio más adelante, ampliarla es extremadamente complicado y arriesgado. Normalmente requiere:

- Parar el sistema completamente
- Redimensionar la partición con herramientas especiales
- Rezar para que no haya corrupción de datos
- Reiniciar el sistema

No podemos "mover" espacio libre de una partición a otra fácilmente. Si tenemos 50GB libres en una partición y otra se ha quedado sin espacio, no hay forma sencilla de transferir ese espacio.

Tampoco podemos combinar varios discos físicos para formar una única partición grande. Cada disco es independiente.

**Con LVM**:

- Podemos **ampliar** volúmenes fácilmente, incluso con el sistema en funcionamiento y sin parar servicios. Los usuarios ni se enterarán.
- Podemos **reducir** volúmenes si necesitamos recuperar espacio para asignarlo a otro volumen.
- Podemos **combinar** varios discos físicos en un único espacio de almacenamiento lógico.
- Podemos crear **snapshots** (copias instantáneas) de volúmenes, ideales para backups o pruebas.
- Podemos **mover** datos entre discos sin detener el sistema ni afectar a las aplicaciones.

**Analogía práctica**: 

Las particiones tradicionales son como habitaciones de una casa con paredes de hormigón. Una vez construidas, cambiar su tamaño implica derribar paredes, lo cual es costoso y arriesgado.

LVM es como una oficina moderna con paneles modulares. Puedes mover los "tabiques" fácilmente, combinar espacios, dividirlos o reorganizarlos según las necesidades cambien, todo sin obras mayores.

En Windows Server existe algo similar llamado **Storage Spaces** o **Espacios de almacenamiento**, aunque LVM es más maduro, estable y potente al tener décadas de desarrollo.

## Conceptos fundamentales de LVM

LVM funciona con tres niveles jerárquicos que debemos entender claramente:

<figure markdown="span" align="center">
  ![](./imgs/lvm/lvm-diagram-linux.png){ width="90%" }
  <figcaption>Niveles jerárquicos de LVM</figcaption>
</figure>


**1. PV (Physical Volume - Volumen Físico)**:

Es la base de todo. Un PV es un disco duro físico (o partición) que hemos "preparado" para que LVM pueda trabajar con él. Básicamente le decimos a LVM: "este disco está disponible para que lo gestiones".

!!! note "Comandos principales:"
    - `pvcreate`: convierte un disco en PV
    - `pvs` o `pvdisplay`: muestra información de los PVs

**2. VG (Volume Group - Grupo de Volúmenes)**:

Es un "contenedor" que agrupa uno o varios PVs. Pensad en el VG como una "bolsa común de espacio" donde depositamos todos nuestros discos. Este espacio conjunto luego lo repartiremos como queramos.

Por ejemplo, si tenemos tres discos de 10GB cada uno, los agrupamos en un VG y tenemos 30GB de espacio total para trabajar.

!!! note "Comandos principales:"
    - `vgcreate`: crea un nuevo grupo de volúmenes
    - `vgs` o `vgdisplay`: muestra información de los VGs

**3. LV (Logical Volume - Volumen Lógico)**:

Es el "volumen" que usaremos realmente. Los LV se crean dentro de un VG, tomando el espacio que necesitemos de la "bolsa común". Este es el que finalmente montaremos como carpeta en el sistema y donde guardaremos datos.

Por ejemplo, de nuestros 30GB totales del VG, podemos crear:
- Un LV de 15GB para datos de empresa
- Un LV de 10GB para carpetas de usuarios
- Un LV de 5GB para datos compartidos

!!! note "Comandos principales:"
    - `lvcreate`: crea un nuevo volumen lógico
    - `lvs` o `lvdisplay`: muestra información de los LVs

**Diagrama conceptual**:

En el siguiente esquema podemos ver cómo unimos 3 discos de 10 GB en un grupo de volúmenes (VG) de 30 GB y después lo repartimos en 3 volúmenes lógicos de distintas capacidades, que montamos en distintas carpetas.

```
Discos físicos:  [Disco 10GB] [Disco 10GB] [Disco 10GB]
                    ↓           ↓             ↓
                    └───────── PVs ───────────┘
                                ↓
                      [VG: vg_datos - 30GB]
                                ↓
                ┌───────────────┴───────────────┐
                ↓               ↓               ↓
        [LV: lv_empresa]  [LV: lv_usuarios]  [LV: lv_compartido]
            15GB              10GB              5GB
                ↓               ↓               ↓
          /srv/empresa    /srv/usuarios    /srv/compartido
```

y teniendo en cuenta los comandos asociados tenemos el siguiente esquema:

<figure markdown="span" align="center">
  ![](./imgs/lvm/lvm-esquema-comandos.png){ width="90%" }
  <figcaption>Esquema conceptual: Comandos</figcaption>
</figure>


## Práctica: crear una estructura LVM

!!!warning "Regla de oro de esta práctica"

    Cada fase termina con una comprobación. Si el resultado no coincide, **parad**. El error más grave en esta práctica es **usar un disco equivocado**: `pvcreate` sobre el disco de datos del apartado anterior (`sdb`) o sobre el del sistema (`sda`) destruye su contenido.

### Instantáneas de esta práctica

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `03-disco-datos` | Al terminar el apartado anterior (punto de partida, con el disco de 5 GB en `/srv/datos`) |
| `04-lvm` | Al final de la Fase 5, con los tres volúmenes lógicos montándose solos tras reiniciar |

### Fase 1. Añadir tres discos

Apagamos el servidor:

```bash
sudo poweroff
```

Con la máquina apagada, en **Configuración → Almacenamiento → Controladora: SATA**, añadimos **tres discos nuevos** de **10 GB**, VDI y reservados dinámicamente, igual que hicimos con el disco de 5 GB. El disco de 5 GB del apartado anterior **se queda** donde está.

Arrancamos el servidor y comprobamos los discos:

```bash
lsblk
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/lsblk-discos-lvm.png){ width="90%" }
  <figcaption>Los tres discos nuevos junto al disco del sistema y al de datos</figcaption>
</figure>

!!!success "Resultado esperado"

    - `sda`: el disco del sistema (25 GB), con el volumen `ubuntu--vg-ubuntu--lv` montado en `/`.
    - `sdb`: el disco de datos del apartado anterior (5 GB), con `sdb1` montada en `/srv/datos`.
    - `sdc`, `sdd` y `sde`: los tres discos nuevos de **10G**, **sin particiones** y sin montar.
    - `sr0`: la unidad de CD/DVD.

!!!failure "Si no coincide"

    Los nombres dependen del orden en que el sistema detecta los discos. Si vuestros discos nuevos tienen otros nombres, **usad los vuestros** en todos los comandos de este apartado. Identificadlos siempre por el tamaño (10G) y porque no tienen particiones. Gracias a que en el apartado anterior usamos el UUID en `/etc/fstab`, `/srv/datos` debe seguir montado aunque cambien los nombres: comprobadlo con `df -h /srv/datos`.

### Fase 2. Crear los volúmenes físicos (PV) y el grupo (VG)

Convertimos los tres discos nuevos en volúmenes físicos que LVM pueda gestionar:

```bash
sudo pvcreate /dev/sdc /dev/sdd /dev/sde
```

Veremos una confirmación por cada disco (`Physical volume "/dev/sdc" successfully created.`). Lo comprobamos:

```bash
sudo pvs
```

!!!success "Resultado esperado"

    - `/dev/sda3` (o la partición del sistema que corresponda): el PV que creó el instalador, dentro del grupo `ubuntu-vg`.
    - `/dev/sdc`, `/dev/sdd` y `/dev/sde`: nuestros tres PV nuevos, con la columna `VG` vacía (todavía no pertenecen a ningún grupo) y `PFree` de unos 10 GB cada uno.

Ahora agrupamos los tres PV en un único grupo llamado `vg_datos`:

```bash
sudo vgcreate vg_datos /dev/sdc /dev/sdd /dev/sde
sudo vgs
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/lsblk_3.png){ width="90%" }
  <figcaption>Los tres discos nuevos como un único VG</figcaption>
</figure>

!!!success "Resultado esperado"

    `vg_datos` con `#PV` = 3, `#LV` = 0 y un tamaño (`VSize`) y espacio libre (`VFree`) de casi 30 GB (LVM reserva un pequeño espacio en cada disco para sus metadatos).

Podemos ver más detalles con:

```bash
sudo vgdisplay vg_datos
```

Muestra, entre otras cosas, el tamaño de las unidades de asignación (**PE**, *Physical Extents*) y cuántas quedan libres. Lo necesitaremos enseguida.

### Fase 3. Crear los volúmenes lógicos (LV)

Creamos tres volúmenes lógicos dentro de `vg_datos`. Son los "discos virtuales" que formatearemos y montaremos.

**Volumen para datos de empresa (15 GB)**:

```bash
sudo lvcreate -L 15G -n lv_empresa vg_datos
```

- `-L 15G`: tamaño del volumen (15 gigabytes)
- `-n lv_empresa`: nombre del volumen lógico
- `vg_datos`: grupo de volúmenes donde se crea

**Volumen para carpetas de usuarios (10 GB)**:

```bash
sudo lvcreate -L 10G -n lv_usuarios vg_datos
```

**Volumen para datos compartidos (5 GB)**:

```bash
sudo lvcreate -L 5G -n lv_compartido vg_datos
```

Este último comando **falla**, y es a propósito. Veremos un mensaje parecido a este:

```
Volume group "vg_datos" has insufficient free space (1277 extents): 1280 required.
```

!!!note "Qué es un *extent* y por qué falta espacio"

    LVM no reparte el espacio byte a byte, sino en bloques de tamaño fijo llamados **extents** (por defecto, de 4 MiB). Un volumen de 5 GB necesita 1280 extents, pero en el grupo solo quedan 1277: el resto se ha usado para los **metadatos** de LVM en cada disco. Por eso 3 discos de 10 GB no dan exactamente 30 GB útiles.

Creamos el último volumen algo más pequeño:

```bash
sudo lvcreate -L 4.5G -n lv_compartido vg_datos
sudo lvs
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/lvs_1.png){ width="90%" }
  <figcaption>Volúmenes lógicos de 15 GB + 10 GB + 4,5 GB</figcaption>
</figure>

!!!success "Resultado esperado"

    `sudo lvs` muestra en `vg_datos` los volúmenes `lv_empresa` (15 GB), `lv_usuarios` (10 GB) y `lv_compartido` (4,5 GB). Además aparece `ubuntu-lv`, el del sistema, en `ubuntu-vg`.

Comprobamos el espacio que queda en el grupo:

```bash
sudo vgs
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/vgs_1.png){ width="90%" }
  <figcaption>Espacio utilizado en los dos VG</figcaption>
</figure>

Quedan unos **500 MB** libres en `vg_datos`, que usaremos más adelante para ampliar un volumen.

### Fase 4. Formatear y montar

Los volúmenes lógicos son como "discos en blanco": necesitan un sistema de archivos. Usamos **ext4**, igual que en el apartado anterior:

```bash
sudo mkfs.ext4 /dev/vg_datos/lv_empresa
sudo mkfs.ext4 /dev/vg_datos/lv_usuarios
sudo mkfs.ext4 /dev/vg_datos/lv_compartido
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/mkfs_1.png){ width="90%" }
  <figcaption>Formateando los volúmenes lógicos</figcaption>
</figure>

Creamos los puntos de montaje en `/srv` (de *service*, la carpeta convencional para los datos que sirve el servidor):

```bash
sudo mkdir -p /srv/empresa /srv/usuarios /srv/compartido
```

El parámetro `-p` (*parents*) crea también las carpetas intermedias que falten, y no da error si la carpeta ya existe.

Montamos cada volumen en su carpeta:

```bash
sudo mount /dev/vg_datos/lv_empresa /srv/empresa
sudo mount /dev/vg_datos/lv_usuarios /srv/usuarios
sudo mount /dev/vg_datos/lv_compartido /srv/compartido
df -h | grep srv
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/Lv_montados_1.png){ width="90%" }
  <figcaption>Volúmenes lógicos montados</figcaption>
</figure>

!!!success "Resultado esperado"

    Aparecen cuatro líneas: `/srv/datos` (el disco del apartado anterior) y los tres volúmenes de LVM, que se muestran como `/dev/mapper/vg_datos-lv_empresa`, etc. Su tamaño es algo menor que el asignado (el sistema de archivos usa una parte para sus estructuras) y el uso es prácticamente 0 %.

### Fase 5. Montaje automático con `/etc/fstab`

Como en el apartado anterior, si reiniciamos ahora los volúmenes **no** se montarán solos. Hacemos una copia de `/etc/fstab` y lo editamos:

```bash
sudo cp /etc/fstab /etc/fstab.backup-lvm
sudo nano /etc/fstab
```

Al final del fichero (debajo de la línea de `/srv/datos`, que **no tocamos**) añadimos:

```
/dev/vg_datos/lv_empresa    /srv/empresa     ext4  defaults,nofail  0  2
/dev/vg_datos/lv_usuarios   /srv/usuarios    ext4  defaults,nofail  0  2
/dev/vg_datos/lv_compartido /srv/compartido  ext4  defaults,nofail  0  2
```

!!!note "¿Por qué aquí no usamos el UUID?"

    En el apartado anterior vimos que `/dev/sdb1` no es un nombre fiable, porque depende del orden de los discos. Las rutas de LVM (`/dev/vg_datos/lv_empresa`) **sí** son fiables: se forman con el nombre del grupo y del volumen, que hemos elegido nosotros y no cambian aunque los discos cambien de orden. Podríamos usar el UUID igualmente, pero no es necesario.

Los campos son los mismos que vimos en el apartado anterior: dispositivo, punto de montaje, tipo, opciones, *dump* y orden de comprobación.

Comprobamos **antes de reiniciar**, desmontando y volviendo a montar desde `/etc/fstab`:

```bash
sudo systemctl daemon-reload
sudo umount /srv/empresa /srv/usuarios /srv/compartido
sudo mount -a
df -h | grep srv
```

!!!success "Resultado esperado"

    `mount -a` no muestra errores y vuelven a aparecer las cuatro líneas de `/srv`.

!!!failure "Si `mount -a` da error"

    **No reiniciéis.** Corregid la línea que indique el mensaje y repetid la comprobación. Si no conseguís arreglarlo, restaurad la copia: `sudo cp /etc/fstab.backup-lvm /etc/fstab`.

Reiniciamos y comprobamos que todo se monta solo:

```bash
sudo reboot
```

```bash
df -h | grep srv
```

!!!success "Resultado esperado"

    Tras el reinicio aparecen montados `/srv/datos`, `/srv/empresa`, `/srv/usuarios` y `/srv/compartido`.

**Instantánea**: apagamos (`sudo poweroff`) y creamos la instantánea `04-lvm`, con la descripción `vg_datos con 3 LV montados por fstab`.

---

## Ampliar un volumen lógico

Una de las grandes ventajas de LVM es que podemos ampliar un volumen **con el sistema en marcha**, sin desmontarlo y sin interrumpir el acceso a los datos. Vamos a ampliar `lv_empresa` con el espacio que nos quedó libre en el grupo.

**1. Comprobar el espacio libre del grupo**:

```bash
sudo vgs vg_datos
```

Tenemos unos 500 MB libres (columna `VFree`), suficientes para añadir 400 MB a un volumen.

**2. Ampliar el volumen lógico**:

```bash
sudo lvextend -L +400M /dev/vg_datos/lv_empresa
```

- `lvextend`: amplía un volumen lógico
- `-L +400M`: **añade** 400 MB al tamaño actual (el `+` indica que es una cantidad adicional, no el tamaño final)
- `/dev/vg_datos/lv_empresa`: el volumen que ampliamos

El comando confirma que el tamaño del volumen ha pasado de 15 GiB a unos 15,4 GiB.

**3. Ampliar el sistema de archivos**:

Hemos ampliado el volumen lógico, pero el sistema de archivos ext4 que hay dentro todavía "cree" que mide 15 GB. Le indicamos que ocupe el espacio nuevo:

```bash
sudo resize2fs /dev/vg_datos/lv_empresa
```

En la salida aparece `on-line resizing required`: confirma que el sistema de archivos se está ampliando montado y en uso.

!!!tip "Las dos cosas a la vez"

    `lvextend` puede ampliar también el sistema de archivos si le añadimos la opción `-r` (`--resizefs`): `sudo lvextend -r -L +400M /dev/vg_datos/lv_empresa`. Aquí lo hacemos en dos pasos para entender que son dos capas distintas: el volumen y el sistema de archivos que contiene.

**4. Comprobar el resultado**:

```bash
sudo lvs vg_datos
df -h /srv/empresa
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/lgextend_1.png){ width="90%" }
  <figcaption>Resultado de la ampliación del volumen</figcaption>
</figure>

!!!success "Resultado esperado"

    `lvs` muestra `lv_empresa` con unos 15,4 GB y `df` muestra que `/srv/empresa` ha crecido en la misma medida.

**Reflexión**: acabamos de ampliar un volumen sin detener el servidor, sin desmontarlo y sin interrumpir el acceso a los datos. Con particiones tradicionales habríamos tenido que hacer una copia de los datos, apagar, volver a particionar, formatear y restaurar.

---

## Ampliar con un nuevo disco

Cuando el grupo se queda sin espacio libre, podemos **añadir un disco nuevo**:

1. Lo convertimos en volumen físico (`pvcreate`).
2. Lo añadimos al **grupo de volúmenes** existente (`vgextend`).
3. Con el espacio nuevo del grupo, ampliamos el **volumen lógico** que queramos (`lvextend` y `resize2fs`), como acabamos de hacer.

Apagamos el servidor (`sudo poweroff`) y, como antes, añadimos en VirtualBox un disco nuevo de **15 GB**. Arrancamos y lo localizamos:

```bash
lsblk
```

!!!success "Resultado esperado"

    Aparece un disco nuevo de **15G** sin particiones, normalmente `sdf`. Si tiene otro nombre, usad el vuestro en los comandos siguientes.

Lo convertimos en volumen físico y lo añadimos a `vg_datos`:

```bash
sudo pvcreate /dev/sdf
sudo vgextend vg_datos /dev/sdf
sudo pvs
sudo vgs vg_datos
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/nuevo_disco.png){ width="90%" }
  <figcaption>El grupo vg_datos con el nuevo disco</figcaption>
</figure>

!!!success "Resultado esperado"

    `pvs` muestra `/dev/sdf` dentro de `vg_datos`, y `vgs` muestra que el grupo tiene ahora 4 PV y unos 15 GB más libres.

Ahora ampliamos `lv_empresa` con 10 GB más:

```bash
sudo lvextend -L +10G /dev/vg_datos/lv_empresa
sudo resize2fs /dev/vg_datos/lv_empresa
df -h /srv/empresa
```

<figure markdown="span" align="center">
  ![](./imgs/lvm/lgextend_2.png){ width="90%" }
  <figcaption>Resultado de la segunda ampliación del volumen lógico</figcaption>
</figure>

Y así podemos seguir creciendo mientras tengamos capacidad física en el servidor.

Por último, si ejecutamos `lsblk` podemos ver que `lv_empresa` aparece debajo de **varios discos**: sus datos están físicamente repartidos entre ellos, aunque para nosotros sea una única carpeta, `/srv/empresa`.

<figure markdown="span" align="center">
  ![](./imgs/lvm/lsblk-lvm-final.png){ width="80%" }
  <figcaption>Ubicación física de /srv/empresa</figcaption>
</figure>

## Comandos útiles de LVM para el día a día

**Ver información resumida**:
```bash
sudo pvs    # Resumen de volúmenes físicos
sudo vgs    # Resumen de grupos de volúmenes
sudo lvs    # Resumen de volúmenes lógicos
```

**Ver información detallada**:
```bash
sudo pvdisplay                           # Detalle de todos los PV
sudo vgdisplay vg_datos                  # Detalle de un VG
sudo lvdisplay /dev/vg_datos/lv_empresa  # Detalle de un LV
```

**Añadir un disco nuevo a un VG existente**:
```bash
sudo pvcreate /dev/sdf          # Preparar el disco nuevo
sudo vgextend vg_datos /dev/sdf # Añadirlo al grupo
```

**Ampliar un volumen lógico y su sistema de archivos**:
```bash
sudo lvextend -L +2G /dev/vg_datos/lv_usuarios
sudo resize2fs /dev/vg_datos/lv_usuarios
```

**Ver estado del montaje**:
```bash
df -h | grep srv    # Espacio de nuestros volúmenes
findmnt /srv/empresa   # Qué hay montado en una carpeta
```
