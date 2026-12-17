---
title: Gestión básica de almacenamiento en Linux
description: Redes híbridas. Linux Server e integración básica con Windows. Discos, particiones, montaje y /etc/fstab
---

## Introducción al almacenamiento en Linux

Cuando trabajamos con servidores Linux, es fundamental comprender cómo funciona el sistema de almacenamiento. A diferencia de Windows, donde cada disco suele aparecer como una letra de unidad independiente (`C:`, `D:`, `E:`), en Linux todo el almacenamiento se integra en un único árbol de directorios que comienza en la raíz `/`.

Esta diferencia conceptual puede resultar confusa al principio, pero en realidad proporciona una flexibilidad extraordinaria. Podemos añadir discos nuevos y "conectarlos" en cualquier punto del sistema de archivos, de forma que para los usuarios y aplicaciones resulte completamente transparente dónde se encuentra físicamente cada dato.

En esta sección vamos a aprender los conceptos fundamentales del almacenamiento en Linux: cómo el sistema detecta los discos, cómo los preparamos para su uso, y cómo los integramos en el árbol de directorios mediante el proceso de montaje.

## El concepto de montaje en Linux

### Diferencias entre Windows y Linux

Para entender el montaje en Linux, primero debemos comprender cómo funciona en Windows, que probablemente nos resulte más familiar.

**En Windows**, cada disco o partición aparece como una unidad independiente con su propia letra. Si tenemos tres discos duros, podríamos tener:

```
C:\ (disco principal con Windows)
D:\ (disco de datos)
E:\ (disco de backups)
```

Cada unidad es como una "isla" separada. Para acceder a los datos del disco D:, debemos cambiar explícitamente a esa unidad. No hay conexión directa entre ellas en el sistema de archivos.

**En Linux**, en cambio, todo el almacenamiento forma parte de un único árbol jerárquico que comienza en la raíz `/`. No existen letras de unidad. Todos los discos, particiones y dispositivos se integran como carpetas dentro de este árbol único.

Por ejemplo, podríamos tener:

```
/ (raíz del sistema)
├── home (carpetas de usuarios)
├── var (datos variables del sistema)
├── srv (datos de servicios)
│   ├── empresa (montado desde un disco adicional)
│   └── backups (montado desde otro disco)
└── boot (archivos de arranque)
```

En este esquema, `/srv/empresa` y `/srv/backups` podrían estar físicamente en discos duros completamente diferentes, pero para el usuario aparecen simplemente como carpetas más dentro del sistema. Esta integración se realiza mediante el proceso de **montaje**.

Otro ejemplo:

<figure markdown="span" align="center">
  ![](./imgs/discos/directorios-dispositivos.png){ width="90%" }
  <figcaption>Esquema de sistema con 3 díscos extra montados</figcaption>
</figure>

### Qué significa "montar" un disco

**Montar** un disco o partición significa conectar su contenido a una carpeta específica del sistema de archivos. Esa carpeta se denomina **punto de montaje**.

Pensemos en una analogía: el sistema de archivos de Linux es como un edificio de oficinas. La estructura del edificio (pasillos, salas, despachos) ya existe. Cuando montamos un disco, es como si colocáramos un archivador adicional en una de esas salas. El archivador (disco) contiene sus propios documentos, pero se accede a él desde una ubicación concreta dentro del edificio.

**Ejemplo práctico**: 

Imaginemos que añadimos un disco duro de 100GB para almacenar datos de la empresa. Podemos:

1. Crear una carpeta `/srv/empresa` (el punto de montaje, una sala vacía en nuestro edificio)
2. Montar el disco en esa carpeta
3. A partir de ese momento, todo lo que guardemos en `/srv/empresa` se almacenará físicamente en ese disco de 100GB

Para los usuarios y aplicaciones, `/srv/empresa` es simplemente otra carpeta más. No necesitan saber que está en un disco separado. Esta transparencia es una de las grandes ventajas de Linux.

### Ventajas del sistema de montaje

Este enfoque proporciona varias ventajas importantes:

**Flexibilidad total**: podemos decidir exactamente dónde queremos que aparezca cada disco. Si necesitamos más espacio para carpetas de usuarios, añadimos un disco y lo montamos en `/home`. Si necesitamos espacio para backups, lo montamos en `/srv/backups`. La estructura lógica permanece clara y ordenada.

**Transparencia**: las aplicaciones y usuarios no necesitan saber en qué disco físico están los datos. Simplemente usan rutas como `/srv/empresa/documentos/informe.pdf` y el sistema se encarga de dirigir la operación al disco correcto.

**Seguridad**: podemos montar discos con diferentes opciones de seguridad. Por ejemplo, un disco con datos sensibles podría montarse como solo lectura, o un disco externo podría montarse sin permitir la ejecución de programas desde él.

**Reorganización sencilla**: si más adelante necesitamos cambiar un disco por otro más grande, podemos copiar los datos al disco nuevo, desmontarlo del punto antiguo, montar el nuevo en el mismo punto, y todo sigue funcionando exactamente igual.

## Identificación de discos y particiones

### Nomenclatura de dispositivos en Linux

Antes de poder trabajar con un disco, necesitamos saber cómo identificarlo en el sistema. Linux asigna nombres específicos a cada dispositivo de almacenamiento.

Los discos duros tradicionales (SATA) y los virtuales (en VirtualBox) aparecen con nombres como:

```
/dev/sda    (primer disco)
/dev/sdb    (segundo disco)
/dev/sdc    (tercer disco)
...
```

Las particiones dentro de cada disco se numeran:

```
/dev/sda1   (primera partición del primer disco)
/dev/sda2   (segunda partición del primer disco)
/dev/sdb1   (primera partición del segundo disco)
...
```

**Importante**: en algunos sistemas, especialmente con discos virtuales, los nombres pueden ser `/dev/vda`, `/dev/vdb`, etc., en lugar de `sda`, `sdb`. El principio es el mismo, solo cambia la letra inicial.

Estos nombres se encuentran siempre en el directorio `/dev/` (de "devices" - dispositivos), que es donde Linux coloca los archivos especiales que representan el hardware del sistema.

### Ver los discos disponibles

Para ver todos los dispositivos de bloque (discos, particiones, etc.) conectados al sistema, usamos el comando `lsblk`:

```bash
lsblk
```

Este comando muestra un árbol con todos los dispositivos de almacenamiento. Una salida típica podría ser:

<!-- CAPTURA: salida de lsblk en srvsergio-lnx recién instalado: sda de 25 GB con sda3 que contiene ubuntu--vg-ubuntu--lv montado en /, y sr0 -->
!!!warning "PENDIENTE (profesor): captura `lsblk-inicial.png`"

    Falta hacer esta captura con Ubuntu Server 26.04 (instalado con LVM) y guardarla en `imgs/discos/`. Sustituye a la antigua `lsblk_1.png`, que no muestra LVM. Borrad este aviso al ponerla.

<figure markdown="span" align="center">
  ![](./imgs/discos/lsblk-inicial.png){ width="90%" }
  <figcaption>Ver los discos disponibles</figcaption>
</figure>

**Interpretación de cada columna**:

- `NAME`: nombre del dispositivo o partición
- `SIZE`: tamaño total
- `TYPE`: tipo (disk=disco completo, part=partición, lvm=volumen LVM)
- `MOUNTPOINTS`: dónde está montado actualmente (si está montado)

En nuestro servidor vemos:

- `sda`: el disco principal de 25 GB, con varias particiones. Como en la instalación elegimos LVM, la raíz del sistema (`/`) no está directamente en una partición, sino en el volumen lógico `ubuntu--vg-ubuntu--lv` (tipo `lvm`), que vive dentro de la última partición de `sda`. Veremos LVM en detalle en el apartado siguiente.
- `sr0`: la unidad de CD/DVD, sin montar.

Un disco que aparece sin `MOUNTPOINTS` no está montado: el sistema lo detecta, pero todavía no podemos acceder a su contenido.

## Práctica: añadir y preparar un disco nuevo

Vamos a realizar el proceso completo de añadir un disco nuevo a nuestro servidor, prepararlo y hacerlo accesible mediante montaje.

!!!warning "Regla de oro de esta práctica"

    Cada fase termina con una comprobación. Si el resultado no coincide, **parad**. En esta práctica hay dos errores que pueden dejarnos sin servidor: **formatear el disco equivocado** (el del sistema) y **un error en `/etc/fstab`**, que puede impedir que el sistema arranque. Por eso hacemos una instantánea antes de empezar.

### Instantáneas de esta práctica

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `02-red-fija` | Al terminar el apartado de red (punto de partida) |
| `03-disco-datos` | Al final de la Fase 6, con el disco montándose solo tras reiniciar |

### Fase 1. Añadir un disco en VirtualBox

Apagamos el servidor de forma ordenada:

```bash
sudo poweroff
```

Con la máquina apagada, en **Configuración → Almacenamiento → Controladora: SATA**, añadimos un disco duro nuevo: **VDI**, **reservado dinámicamente**, de **5 GB**.

Arrancamos el servidor, nos conectamos (por consola o por `ssh`) y comprobamos que el sistema detecta el disco:

```bash
lsblk
```

!!!success "Resultado esperado"

    Aparece un disco nuevo, `sdb`, de **5G**, de tipo `disk`, **sin particiones** y sin punto de montaje.

!!!failure "Si no coincide"

    - **No aparece ningún disco nuevo**: comprobad en VirtualBox que el disco está conectado a la controladora SATA de esta máquina.
    - **El disco nuevo tiene otro nombre** (`sdc`, `vdb`...): no pasa nada, pero a partir de aquí usad **vuestro nombre** en lugar de `sdb` en todos los comandos.

!!!warning "Identificad el disco por su tamaño"

    Antes de particionar o formatear, aseguraos de que trabajáis con el disco de **5 GB sin particiones**. Si ejecutamos `fdisk` o `mkfs` sobre `sda`, **borraremos el sistema**.

### Fase 2. Particionar el disco

Aunque tenemos un disco de 5 GB, el sistema no puede usarlo directamente: primero debemos crear al menos una partición.

Una **partición** es una división lógica de un disco. Podemos crear una única partición que ocupe todo el disco, o dividirlo en varias. En nuestro caso, crearemos una única partición que use todo el espacio disponible.

Utilizaremos la herramienta `fdisk`:

```bash
sudo fdisk /dev/sdb
```

Este comando inicia un modo interactivo. Veremos un prompt `Command (m for help):` esperando nuestras órdenes.

**Secuencia de comandos a ejecutar**:

1. Escribimos `n` (*new*, nueva partición) y pulsamos Enter
2. Elegimos `p` (*primary*, partición primaria) y pulsamos Enter
3. Número de partición: pulsamos Enter para aceptar el valor por defecto (1)
4. Primer sector: pulsamos Enter para aceptar el valor por defecto
5. Último sector: pulsamos Enter para usar todo el espacio disponible
6. Escribimos `w` (*write*, escribir cambios) y pulsamos Enter

La herramienta guardará los cambios y saldrá.

<figure markdown="span" align="center">
  ![](./imgs/discos/fdisk_sdb.png){ width="90%" }
  <figcaption>Particionando el nuevo disco</figcaption>
</figure>

Comprobamos:

```bash
lsblk /dev/sdb
```

!!!success "Resultado esperado"

    Debajo de `sdb` aparece `sdb1`, de tipo `part`, que ocupa prácticamente los 5 GB del disco.

!!!failure "Si no coincide"

    Si salimos de `fdisk` sin escribir `w`, no se guarda nada. Repetid la secuencia.

### Fase 3. Crear un sistema de archivos

La partición existe, pero está "vacía" a nivel lógico. Necesita un sistema de archivos para poder almacenar datos de forma organizada.

El sistema de archivos es como el "índice" que permite al sistema operativo saber dónde está cada archivo, cómo se llama, qué permisos tiene, etc. Sin sistema de archivos, el disco sería simplemente un montón de bytes sin estructura.

En Linux, el sistema de archivos más común es **ext4** (*Fourth Extended Filesystem*). Es maduro, estable, eficiente y ampliamente compatible.

Creamos el sistema de archivos ext4 en nuestra partición (¡en `sdb1`, no en `sdb` ni en `sda`!):

```bash
sudo mkfs.ext4 /dev/sdb1
```

<figure markdown="span" align="center">
  ![](./imgs/discos/mkfs_ntfs.png){ width="90%" }
  <figcaption>Formateando la nueva partición</figcaption>
</figure>

Comprobamos el sistema de archivos y anotamos su **UUID**, que necesitaremos en la Fase 6:

```bash
sudo blkid /dev/sdb1
```

!!!success "Resultado esperado"

    Una línea con `UUID="..."` y `TYPE="ext4"`.

### Fase 4. Crear el punto de montaje y montar

Antes de montar el disco, necesitamos decidir **dónde** queremos que aparezca en el árbol de directorios. Vamos a montarlo en `/srv/datos`, un lugar apropiado para datos de servicios del servidor. La carpeta `/srv` ya existe en Ubuntu; creamos dentro el punto de montaje:

```bash
sudo mkdir /srv/datos
ls -l /srv/
```

<figure markdown="span" align="center">
  ![](./imgs/discos/mkdir_srv_datos.png){ width="90%" }
  <figcaption>Preparando la carpeta para montar la unidad</figcaption>
</figure>

Ahora conectamos la partición formateada a la carpeta que acabamos de crear:

```bash
sudo mount /dev/sdb1 /srv/datos
```

Este comando no muestra ninguna salida si todo va bien. Lo comprobamos con `df` (*disk free*), que muestra los sistemas de archivos montados y su espacio libre; la opción `-h` muestra los tamaños en formato legible (GB, MB...):

```bash
df -h /srv/datos
```

<figure markdown="span" align="center">
  ![](./imgs/discos/mount_sdb1.png){ width="90%" }
  <figcaption>Unidad montada en la carpeta</figcaption>
</figure>

!!!success "Resultado esperado"

    `/dev/sdb1` montado en `/srv/datos`, con algo menos de 5 GB de tamaño (el sistema de archivos usa una parte para sus estructuras internas).

### Fase 5. Probar el disco

Creamos un archivo y una carpeta con contenido:

```bash
sudo touch /srv/datos/prueba.txt
sudo mkdir /srv/datos/documentos
echo "Archivo de prueba en disco adicional" | sudo tee /srv/datos/documentos/info.txt
ls -l /srv/datos/
cat /srv/datos/documentos/info.txt
```

<figure markdown="span" align="center">
  ![](./imgs/discos/ls_srv_datos_2.png){ width="90%" }
  <figcaption>Contenido de la carpeta</figcaption>
</figure>

!!!success "Resultado esperado"

    En `/srv/datos` aparecen `lost+found`, `prueba.txt` y `documentos`, y `cat` muestra el texto de `info.txt`.

    `lost+found` es una carpeta especial que ext4 crea automáticamente para recuperar datos si hay errores en el sistema de archivos.

### Fase 6. Montaje automático con `/etc/fstab`

Si reiniciamos ahora, el disco **no se montará automáticamente**: `/srv/datos` aparecería vacío y tendríamos que volver a montarlo a mano.

Para que se monte en cada arranque lo añadimos a `/etc/fstab` (*file systems table*), el fichero que lista los sistemas de archivos que se montan al iniciar el sistema.

!!!warning "Un error en `/etc/fstab` puede impedir que el sistema arranque"

    Antes de tocarlo, haced una copia:

    ```bash
    sudo cp /etc/fstab /etc/fstab.backup
    ```

    Y tened a mano la instantánea `02-red-fija`.

!!!note "Por qué usamos el UUID y no `/dev/sdb1`"

    Los nombres `sda`, `sdb`... **no son fijos**: dependen del orden en que el sistema detecta los discos. Si mañana añadimos otro disco (lo haremos en el apartado de LVM), nuestro disco de datos podría pasar a llamarse `sdc`, y una línea con `/dev/sdb1` montaría el disco equivocado o haría fallar el arranque. El **UUID** es un identificador único que se guarda en el propio sistema de archivos y no cambia.

Editamos el fichero:

```bash
sudo nano /etc/fstab
```

Veremos las líneas que creó el instalador (la de `/`, la de `/boot` y la del fichero de intercambio, *swap*). **No las toquéis.** Nos desplazamos hasta el final y añadimos esta línea, con el UUID que anotamos en la Fase 3 (sin comillas):

```
UUID=el-uuid-de-sdb1  /srv/datos  ext4  defaults,nofail  0  2
```

!!!note "Explicación de cada campo (separados por espacios o tabuladores)"

    1. `UUID=...`: el sistema de archivos que se va a montar.
    2. `/srv/datos`: punto de montaje.
    3. `ext4`: tipo de sistema de archivos.
    4. `defaults,nofail`: opciones de montaje. `defaults` usa las opciones por defecto (lectura/escritura, permitir ejecución...). `nofail` hace que, si el disco no está, el sistema arranque igualmente en lugar de detenerse con un error.
    5. `0`: *dump*, copia automática con la herramienta `dump`. `0` = no.
    6. `2`: orden de comprobación al arrancar. `0` = no comprobar, `1` = comprobar primero (solo para `/`), `2` = comprobar después.

!!!tip "No copiéis el UUID a mano"

    Si trabajamos por `ssh`, podemos copiar el UUID de la salida de `blkid` y pegarlo en `nano`. También podemos añadir la línea sin abrir el editor:

    ```bash
    echo "UUID=$(sudo blkid -s UUID -o value /dev/sdb1)  /srv/datos  ext4  defaults,nofail  0  2" | sudo tee -a /etc/fstab
    ```

    Fijaos en el `-a` de `tee`: **añade** al final. Sin él, sobrescribiríamos el fichero completo.

Guardamos (`Ctrl+O`, `Enter`) y salimos (`Ctrl+X`).

**Comprobar antes de reiniciar** (paso crítico). Desmontamos el disco y pedimos al sistema que monte todo lo que hay en `/etc/fstab`:

```bash
sudo systemctl daemon-reload
sudo umount /srv/datos
sudo mount -a
df -h /srv/datos
```

`systemctl daemon-reload` hace que systemd vuelva a leer `/etc/fstab`; si no lo hacemos, `mount -a` puede avisarnos de que systemd sigue usando la versión anterior. `mount -a` monta todo lo que esté en `/etc/fstab` y aún no esté montado: si hay un error en nuestra línea, nos lo dirá ahora y no en el siguiente arranque.

!!!success "Resultado esperado"

    `mount -a` no muestra ningún error y `df -h /srv/datos` vuelve a mostrar el disco montado.

!!!failure "Si `mount -a` da error"

    **No reiniciéis.** Leed el mensaje (normalmente indica la línea de `/etc/fstab`), corregid la línea con `sudo nano /etc/fstab` y repetid la comprobación. Si no conseguís arreglarlo, restaurad la copia: `sudo cp /etc/fstab.backup /etc/fstab`.

**Probar con un reinicio**:

```bash
sudo reboot
```

Tras el reinicio comprobamos que el disco se ha montado solo y que nuestros archivos siguen ahí:

```bash
df -h /srv/datos
ls -l /srv/datos/
cat /srv/datos/documentos/info.txt
```

!!!success "Resultado esperado"

    El disco aparece montado en `/srv/datos` y vemos `prueba.txt` y `documentos/info.txt`.

!!!failure "Si el servidor no arranca o entra en modo de emergencia"

    Restaurad la instantánea `02-red-fija` y repetid la práctica desde la Fase 1, revisando la línea de `/etc/fstab` antes de reiniciar.

**Instantánea**: apagamos (`sudo poweroff`) y creamos la instantánea `03-disco-datos`, con la descripción `Disco de 5 GB montado en /srv/datos por UUID`.

## Permisos y propiedad de carpetas montadas

Cuando montamos un disco, la carpeta raíz de ese disco pertenece por defecto al usuario `root`. Esto significa que los usuarios normales no pueden crear archivos en él sin usar `sudo`.

Si queremos que un usuario específico (por ejemplo, nuestro usuario `sergio`) pueda escribir libremente en `/srv/datos`, debemos cambiar la propiedad de la carpeta:

```bash
sudo chown sergio:sergio /srv/datos
```

Este comando cambia el propietario y el grupo de `/srv/datos` a `sergio`. A partir de ahora, el usuario `sergio` puede crear y modificar archivos en esa carpeta sin necesidad de `sudo`.

Verificamos el cambio:

```bash
ls -ld /srv/datos
```

```
drwxr-xr-x 4 sergio sergio 4096 ... /srv/datos
```

Ahora podemos crear archivos sin `sudo`:

```bash
touch /srv/datos/mi_archivo.txt
ls -l /srv/datos/
```

```
-rw-r--r-- 1 sergio sergio    0 ... mi_archivo.txt
```

El archivo pertenece a `sergio` y lo hemos creado sin privilegios de superusuario.

## Desmontar un disco

Si en algún momento necesitamos desconectar el disco del sistema (por ejemplo, para mantenimiento o para moverlo a otro punto de montaje), usamos el comando `umount` (sin 'n'):

```bash
sudo umount /srv/datos
```

Este comando desmonta el sistema de archivos. La carpeta `/srv/datos` volverá a estar vacía (pero seguirá existiendo).

Verificamos:

```bash
df -h | grep datos
```

No deberíamos ver ninguna salida, confirmando que el disco ya no está montado.

Si intentamos listar el contenido:

```bash
ls /srv/datos/
```

La carpeta aparecerá vacía (o solo mostrará archivos que estuvieran ahí antes de montar el disco).

**Importante**: no podemos desmontar un disco que esté en uso. Si algún proceso está accediendo a archivos en ese disco, o si algún usuario tiene su directorio de trabajo en él, `umount` dará un error:

```
umount: /srv/datos: target is busy
```

En ese caso, debemos cerrar todos los procesos que estén usando ese disco antes de poder desmontarlo.

Para volver a montarlo:

```bash
sudo mount /dev/sdb1 /srv/datos
```

O simplemente:

```bash
sudo mount -a
```

Que monta todo lo que esté en `/etc/fstab`.

## Comandos útiles para gestión de almacenamiento

Aquí tenemos un resumen de los comandos más importantes que hemos visto:

**Ver discos y particiones**:
```bash
lsblk                    # Lista todos los dispositivos de bloque
sudo fdisk -l            # Lista discos y particiones con detalles
```

**Ver espacio en discos montados**:
```bash
df -h                    # Espacio de todos los sistemas de archivos montados
df -h /srv/datos         # Espacio de un punto de montaje específico
```

**Ver uso de espacio en carpetas**:
```bash
du -sh /srv/datos/*      # Tamaño de cada subcarpeta
du -sh /srv/datos        # Tamaño total de la carpeta
```

**Montar y desmontar**:
```bash
sudo mount /dev/sdb1 /srv/datos    # Montar manualmente
sudo umount /srv/datos             # Desmontar
sudo mount -a                      # Montar todo lo de /etc/fstab
```

**Verificar fstab**:
```bash
cat /etc/fstab           # Ver el contenido actual
sudo mount -a            # Probar que no hay errores
```

## Reflexión final

Hemos completado el ciclo completo de añadir un disco nuevo a un sistema Linux:

1. Añadir el disco físico (en VirtualBox)
2. Verificar que el sistema lo detecta
3. Particionarlo
4. Crear un sistema de archivos en la partición
5. Crear un punto de montaje
6. Montar el disco
7. Configurar el montaje automático
8. Verificar que todo funciona correctamente

Este proceso es fundamental en la administración de servidores Linux. Entender cómo funciona el montaje nos da el control total sobre cómo organizamos el almacenamiento de nuestro sistema, permitiéndonos adaptarlo perfectamente a las necesidades de cada situación.

Ahora que comprendemos los fundamentos del montaje y la gestión básica de discos, estamos preparados para aprender sobre LVM (Logical Volume Manager), que añade una capa de abstracción y flexibilidad extraordinaria sobre estos conceptos básicos que acabamos de dominar.