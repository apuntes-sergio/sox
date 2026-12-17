---
title: Instalación y configuración básica de Samba
description: Redes híbridas. Linux Server e integración básica con Windows. Recursos compartidos por departamento con Samba y usuarios locales
---

## Qué es Samba y para qué sirve

**Samba** es una suite de software que permite que sistemas Linux/Unix compartan carpetas, archivos e impresoras con sistemas Windows de forma nativa y transparente.

Samba implementa el protocolo **SMB/CIFS** (Server Message Block / Common Internet File System), que es exactamente el mismo protocolo que Windows usa para compartir recursos en red. Esto significa que desde un cliente Windows, acceder a una carpeta compartida de Linux con Samba es idéntico a acceder a una carpeta compartida de otro Windows. El usuario no nota ninguna diferencia.

**¿Por qué necesitamos Samba?**

Windows y Linux hablan "idiomas" diferentes para compartir archivos. Windows usa SMB/CIFS. Linux históricamente usaba NFS (Network File System). Sin Samba, los clientes Windows no podrían acceder a carpetas compartidas en servidores Linux.

Samba actúa como un "traductor" que hace que el servidor Linux hable SMB perfectamente, permitiendo la integración con redes Windows.

Algunos de los usos comunes de `Samba` en *GNU/Linux* son:

- **Compartir archivos**: Samba permite compartir archivos y directorios entre sistemas operativos diferentes, lo que facilita la transferencia de archivos entre ellos.
- **Compartir impresoras**: Samba también puede utilizarse para compartir impresoras en una red local.
- **Autenticación de usuarios**: Samba puede utilizarse para autenticar usuarios en una red local.
- **Controlador de dominio**: Samba puede actuar como un controlador de dominio en una red local.

### Qué vamos a montar

En este apartado y en el siguiente vamos a convertir nuestro servidor en el **servidor de ficheros de ISCASOX**. Usaremos el volumen lógico `lv_empresa` (montado en `/srv/empresa`) que creamos con LVM:

| Recurso | Carpeta | Quién entra |
|---------|---------|-------------|
| `gestion` | `/srv/empresa/gestion` | Solo el departamento de gestión |
| `taller` | `/srv/empresa/taller` | Solo el departamento de taller |
| `comun` | `/srv/empresa/comun` | Todos los empleados |

Lo haremos en dos pasos:

1. **En este apartado**, el servidor funciona de forma independiente (*standalone*), con **usuarios y grupos locales** creados en el propio Linux. Así comprobamos que Samba, las carpetas y los permisos funcionan, sin depender todavía del dominio.
2. **En el apartado siguiente**, uniremos el servidor al dominio y los **mismos recursos** pasarán a usar los usuarios y grupos del Active Directory.

!!!warning "Regla de oro de este apartado"

    Cada fase termina con una comprobación. Si el resultado no coincide, **parad** y resolvedlo antes de seguir. Si aquí algo falla, en el apartado del dominio no sabremos si el problema es de Samba o de Active Directory.

### Instantáneas de este apartado

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `04-lvm` | Al terminar el apartado de LVM (punto de partida) |
| `05-samba-local` | Al final de la Fase 6, con los recursos funcionando desde Windows |

### Datos de nuestro entorno

| Dato | Valor en estos apuntes |
|------|------------------------|
| Servidor Linux | `srvsergio-lnx`, IP `192.168.100.10` |
| Grupos locales | `gestion`, `taller` y `empleados` (todos) |
| Usuarios locales de prueba | `ana` (gestión) y `luis` (taller) |
| Cliente Windows | Un Windows 11 de la red `red_departamentos` |

---

## Fase 1. Instalar Samba

Partimos de la instantánea `04-lvm`. Comprobamos primero que `/srv/empresa` está montado:

```bash
df -h /srv/empresa
```

Instalamos Samba y el cliente `smbclient`, que usaremos para hacer pruebas desde el propio servidor:

```bash
sudo apt update
sudo apt install -y samba smbclient
```

Comprobamos que el servicio está activo:

```bash
systemctl status smbd --no-pager
```

!!!success "Resultado esperado"

    `Active: active (running)` y, en la línea `Loaded`, `enabled` (el servicio arrancará solo en cada inicio).

!!!failure "Si no coincide"

    Si el servicio no está activo, lo arrancamos y lo habilitamos con `sudo systemctl enable --now smbd` y volvemos a comprobarlo. Si sigue sin arrancar, mirad el error con `sudo journalctl -u smbd -n 20`.

<!-- VERIFICAR (profesor): en 26.04, si nmbd se instala y queda activo con el paquete samba (systemctl status nmbd). No lo necesitamos porque accedemos por IP. -->

**Cortafuegos**: Ubuntu Server trae el cortafuegos `ufw` desactivado. Lo comprobamos:

```bash
sudo ufw status
```

Si muestra `Status: inactive`, no hay que hacer nada. Si estuviera activo, abriríamos Samba con `sudo ufw allow samba`.

---

## Fase 2. Usuarios y grupos locales

Samba necesita que los usuarios existan **en el sistema Linux** y, además, en su propia base de datos de contraseñas.

Creamos los grupos de los departamentos y el grupo de todos los empleados:

```bash
sudo groupadd gestion
sudo groupadd taller
sudo groupadd empleados
```

Creamos los usuarios. No necesitan carpeta personal ni iniciar sesión en el servidor, solo acceder a los recursos compartidos:

```bash
sudo useradd -M -s /usr/sbin/nologin -G gestion,empleados ana
sudo useradd -M -s /usr/sbin/nologin -G taller,empleados luis
```

- `-M`: no crea carpeta personal.
- `-s /usr/sbin/nologin`: no permite iniciar sesión en el servidor.
- `-G gestion,empleados`: grupos secundarios del usuario.

Les damos de alta en Samba, con su contraseña de Samba:

```bash
sudo smbpasswd -a ana
sudo smbpasswd -a luis
```

Comprobamos:

```bash
id ana
id luis
sudo pdbedit -L
```

!!!success "Resultado esperado"

    - `id ana` muestra los grupos `gestion` y `empleados`; `id luis`, `taller` y `empleados`.
    - `pdbedit -L` lista a `ana` y a `luis`.

---

## Fase 3. Carpetas y permisos

Creamos una carpeta por recurso dentro de `lv_empresa`:

```bash
sudo mkdir /srv/empresa/gestion /srv/empresa/taller /srv/empresa/comun
```

Asignamos a cada carpeta su grupo:

```bash
sudo chgrp gestion /srv/empresa/gestion
sudo chgrp taller /srv/empresa/taller
sudo chgrp empleados /srv/empresa/comun
```

Y los permisos:

```bash
sudo chmod 2770 /srv/empresa/gestion /srv/empresa/taller /srv/empresa/comun
```

!!!note "Qué significa `2770`"

    - `7` para el propietario (`root`) y `7` para el grupo: lectura, escritura y acceso.
    - `0` para el resto: nadie más puede entrar.
    - El `2` inicial activa el bit **SGID**: todo lo que se cree dentro hereda el grupo de la carpeta. Así, un documento que cree `ana` en `gestion` pertenecerá al grupo `gestion` y lo podrán abrir sus compañeros.

Comprobamos:

```bash
ls -l /srv/empresa/
```

!!!success "Resultado esperado"



    <figure markdown="span" align="center">
        ![](./imgs/samba/carpetas_creadas.png){ width="90%" }
        <figcaption>Resultado esperado</figcaption>
    </figure>

    La `s` en la posición del grupo indica que el bit SGID está activo. Además aparecerá `lost+found`, que ya estaba.

---

## Fase 4. Configurar los recursos en Samba

El fichero de configuración de Samba es `/etc/samba/smb.conf`. Hacemos una copia antes de modificarlo:

```bash
sudo cp /etc/samba/smb.conf /etc/samba/smb.conf.original
sudo nano /etc/samba/smb.conf
```

El fichero es largo y tiene muchas líneas comentadas (empiezan por `#` o `;`). La sección `[global]` que trae Ubuntu nos sirve tal cual: el servidor funciona como servidor independiente (`server role = standalone server`). Nos desplazamos al final del fichero (`Ctrl+End` o `Alt+/` en nano) y añadimos:

```ini
[gestion]
   comment = Departamento de gestión
   path = /srv/empresa/gestion
   read only = no
   valid users = @gestion
   create mask = 0660
   directory mask = 2770

[taller]
   comment = Departamento de taller
   path = /srv/empresa/taller
   read only = no
   valid users = @taller
   create mask = 0660
   directory mask = 2770

[comun]
   comment = Documentos comunes de ISCASOX
   path = /srv/empresa/comun
   read only = no
   valid users = @empleados
   create mask = 0660
   directory mask = 2770
```

!!!note "Explicación de cada parámetro"

    - `[gestion]`: nombre del recurso, el que verán los clientes Windows.
    - `comment`: descripción del recurso.
    - `path`: carpeta real en el servidor.
    - `read only = no`: permite escribir.
    - `valid users = @gestion`: solo pueden entrar los usuarios del grupo `gestion` (la `@` indica que es un grupo).
    - `create mask = 0660`: los archivos nuevos se crean con lectura y escritura para el propietario y el grupo, y nada para el resto.
    - `directory mask = 2770`: las carpetas nuevas se crean como la carpeta principal, con SGID.

!!!warning "Dos niveles de permisos"

    Para entrar en un recurso y escribir en él hay que superar **dos** controles: el de **Samba** (`valid users`, `read only`) y el de **Linux** (los permisos de la carpeta que pusimos en la Fase 3). Si cualquiera de los dos lo impide, el acceso falla.

Comprobamos la sintaxis:

```bash
testparm -s
```

`testparm` lee `smb.conf`, avisa de los errores y muestra la configuración que se aplicará.

!!!success "Resultado esperado"

    Aparece `Loaded services file OK.` y, en la configuración que muestra, los recursos `[gestion]`, `[taller]` y `[comun]`.

!!!failure "Si `testparm` muestra errores"

    Leed el mensaje: indica el parámetro que no reconoce. Lo habitual es un error al escribir un nombre (por ejemplo, `valid user` en lugar de `valid users`). Corregidlo y repetid `testparm -s`.

Aplicamos los cambios:

```bash
sudo systemctl restart smbd
```

---

## Fase 5. Probar desde el propio servidor

Antes de ir a Windows, probamos con `smbclient`. Si aquí falla, el problema está en el servidor y no en la red ni en Windows.

Listamos los recursos que ve `ana` (nos pedirá su contraseña de Samba):

```bash
smbclient -L localhost -U ana
```

Entramos en `gestion` como `ana`, creamos una carpeta y la listamos:

```bash
smbclient //localhost/gestion -U ana -c 'mkdir prueba-ana; ls'
```

Y comprobamos que `luis` **no** puede entrar en `gestion`:

```bash
smbclient //localhost/gestion -U luis -c 'ls'
```

!!!success "Resultado esperado"

    <figure markdown="span" align="center">
        ![](./imgs/samba/smbclient-pruebas.png){ width="80%" }
        <figcaption>Pruebas de acceso con smbclient</figcaption>
    </figure>


    - La lista incluye `gestion`, `taller` y `comun`.
    - `ana` crea `prueba-ana` en `gestion` y la ve en el listado.
    - `luis` recibe un error de acceso denegado (`NT_STATUS_ACCESS_DENIED`).

Comprobamos también en Linux que la carpeta creada ha heredado el grupo:

```bash
ls -l /srv/empresa/gestion/
```

Debe aparecer `prueba-ana` con propietario `ana` y grupo `gestion`.

<figure markdown="span" align="center">
    ![](./imgs/samba/smbclient-pruebas-ana.png){ width="80%" }
    <figcaption>Fichero creado ana y que ahora es propietaria (gracias a la `s`)</figcaption>
</figure>

!!!failure "Si no coincide"

    - **`NT_STATUS_LOGON_FAILURE`**: usuario o contraseña de Samba incorrectos. Repetid `sudo smbpasswd -a` para ese usuario.
    - **`ana` no puede entrar en `gestion`**: revisad `id ana` (Fase 2) y la línea `valid users` (Fase 4).
    - **`ana` entra pero no puede crear la carpeta**: el problema son los permisos de Linux. Revisad `ls -l /srv/empresa/` (Fase 3).
    - **`luis` sí puede entrar en `gestion`**: revisad que `valid users` está dentro de la sección `[gestion]` y que habéis reiniciado `smbd`.

---

## Fase 6. Probar desde Windows

Desde un equipo Windows 11 de la red `red_departamentos`, abrimos el **Explorador de archivos** y escribimos en la barra de direcciones:

```
\\192.168.100.10
```

Cuando pida credenciales, escribimos el usuario **con el nombre del servidor delante**, para que Windows no lo confunda con un usuario del dominio:

- Usuario: `srvsergio-lnx\ana`
- Contraseña: la de Samba de `ana`


<div style="text-align: center;" markdown>
![](./imgs/samba/windows-recursos.png){ width="40%" }
![](./imgs/samba/windows-recursos_1.png){ width="40%" }

*Recursos del servidor Linux vistos desde Windows*
</div>

!!!success "Resultado esperado"

    - Vemos los recursos `comun`, `gestion` y `taller`.
    - Como `ana`, podemos entrar y crear archivos en `gestion` y en `comun`.
    - Al entrar en `taller`, Windows deniega el acceso.

!!!tip "Windows recuerda las credenciales"

    Windows mantiene abierta la conexión con el servidor usando el primer usuario con el que entramos. Para probar con `luis` sin reiniciar el cliente, cerramos antes las conexiones desde una terminal de Windows:

    ```
    net use * /delete /y
    ```

    y volvemos a abrir `\\192.168.100.10`. Si sigue entrando con el usuario anterior, cerrad sesión en Windows y volved a entrar.

!!!note "¿Y una carpeta pública, sin contraseña?"

    Samba permite recursos de invitado (`guest ok = yes`), pero las versiones actuales de Windows 11 **bloquean por defecto** el acceso como invitado a recursos SMB, por seguridad. Por eso no lo usamos: en una empresa, todos los accesos deben estar identificados.

<!-- VERIFICAR (profesor): que desde Windows 11 (en dominio y fuera de él) un recurso guest ok = yes de Samba se rechaza; antes el apunte lo atribuía a estar en el dominio -->

### Instantánea

Apagamos el servidor (`sudo poweroff`) y creamos la instantánea `05-samba-local`, con la descripción `Samba standalone: gestion, taller y comun con usuarios locales`.

En el apartado siguiente uniremos el servidor al dominio y sustituiremos `ana`, `luis` y los grupos locales por los usuarios y grupos del Active Directory.

---

## Ampliación de la información

A continuación ampliamos la información sobre la configuración de Samba. No es necesario para la práctica, pero sirve de referencia.

### El fichero `/etc/samba/smb.conf`

La configuración de SAMBA, tanto servidor como cliente, se realiza en el fichero `/etc/samba/smb.conf`. Este fichero establece las características de SAMBA y los recursos que se compartirán en la red. Aunque este fichero posee un gran número de opciones, la configuración del mismo suele ser sencilla, dado que el valor por defecto es apropiado para casi todas las opciones y casos posibles.

Como punto importante, resaltar que se consideran comentarios todas las líneas que comienzan por `#` y por `;` (punto y coma), utilizándose generalmente el símbolo `#` para los comentarios formales y el punto y coma para comentar opciones de configuración. Además, el símbolo `\` indica que la línea continúa en la línea siguiente,
por lo que debe ignorarse el retorno de carro insertado a continuación.

De forma general, podemos considerar el fichero de configuración dividido en diferentes secciones. El comienzo de cada sección se indica mediante la etiqueta ***[nombre de sección]***, siendo el final de una sección el comienzo de la siguiente. 

Por defecto, el fichero se puede dividir en dos partes, una con la sección `[global]` y otra para el resto de recursos compartidos.

Antes de nada, recordad que antes de manipular este tipo de ficheros, es aconsejable realizar una copia:

```bash
cp /etc/samba/smb.conf /etc/samba/smb_copia.conf
``` 

#### Sección `[global]`

La sección `[global]` define los parámetros de SAMBA del nivel global, así como los valores por defecto para el resto de parámetros en otras secciones si no se especifican en las mismas.

#### Configuración del tipo de servidor : `server role`

Es importante antes de nada tener en cuenta el tipo de servidor que vamos a configurar con samba: el parámetro `server role` se utiliza para especificar el papel que el servidor **Samba** desempeñará en la red. Este parámetro determina si el servidor actuará como un ***controlador de dominio***, un ***servidor autónomo*** o en algún ***otro*** rol específico.

En la siguiente tabla se muestran los valores posibles de este parámetro:

| Valor | Descripción |
|-------|-------------|
| `auto` (predeterminado) | Samba deduce el papel a partir del parámetro `security`. |
| **`standalone server`** | Servidor independiente, con sus propios usuarios. Es el que usamos en este apartado. |
| **`member server`** | Servidor miembro de un dominio. Con un dominio Active Directory se usa junto a `security = ADS`, como haremos en el apartado siguiente. |
| `classic primary domain controller` | Controlador de dominio al estilo NT4. Obsoleto. |
| `classic backup domain controller` | Controlador de dominio de respaldo al estilo NT4. Obsoleto. |
| `active directory domain controller` | Samba actúa como controlador de dominio de Active Directory. |

En nuestro caso solo usaremos los dos marcados en negrita:

```
server role = standalone server
server role = member server
```

#### Opciones de configuración principales

Las principales opciones de configuración de la sección global de SAMBA son:

| Opción | Descripción | Valor por defecto | 
| --- | --- | --- |  
| workgroup | Nombre del grupo de trabajo o dominio de SAMBA. | Ninguno.  | 
| server string | Descripción del equipo en el dominio o grupo de trabajo. | Ninguno. | 
| netbios name | Nombre del ordenador SAMBA. | Nombre DNS. | 
| interfaces | Interfaces que utilizará SAMBA. Puede ser un interface (eth0), una dirección IP, una  dirección IP/mascara o una dirección broadcast/mascara. | Todos los interfaces excepto el de loopback. | 
| security | Nivel de seguridad. | user | 
| passdb backend | Modo de almacenamiento de las contraseñas. | tdbsam
| null passwords | Permitir el acceso de usuarios con contraseña nula. | no
| map to guest | Indica cuando un acceso debe considerarse como invitado. | Never | 
| hosts allow | Permite restringir los ordenadores y/o redes que pueden acceder al servidor. | Permiso a todos los ordenadores. | 
| log file | Fichero de log | /var/log/samba/log.%m | 
| max log size | Tamaño máximo del fichero de log (en KB) | 5000 | 

Un sencillo ejemplo de sección [global] es el siguiente:

```
[global]
workgroup = WORKGROUP
server string = SAMBA %v en %L
server role = standalone server
netbios name = glup
security = user
passdb backend = tdbsam
map to guest = Never
hosts allow = 192.168.13. 192.168.56.
```

Donde `%v` se sustituye por la versión de SAMBA y `%L` por el nombre del ordenador SAMBA.

#### Resto de secciones 

En el resto de secciones podemos diferenciar en tres tipos: 

Por una parte, la sección `[homes]` define un recurso de red para cada usuario conocido por SAMBA y lo asocia al directorio raíz de cada usuario del ordenador servidor de SAMBA. Esta sección funciona como opción por defecto, pues un servidor SAMBA intenta primero comprobar si existe un servicio con ese nombre. Si no se
encuentra, la solicitud se trata como un nombre de usuario y se busca en el fichero local de contraseñas. Si el nombre existe y la clave es correcta, se crea un servicio, cuyo nombre se cambia de [homes] al nombre local del usuario y, si no se especifica otro valor, se utiliza el directorio raíz del usuario.

Por otra parte, la sección `[printers]` define un recurso compartido para cada nombre de impresora conocida por SAMBA, que suelen ser las impresoras especificadas en el fichero `/etc/printcap` del ordenador. Su funcionamiento es similar al de la sección [homes].

Por último, cualquier otro recurso (directorio o impresora) que se quiera compartir, debe especificarse creando una sección adicional en el fichero de configuración, donde el nombre de la sección se corresponderá con el nombre con el que el recurso será conocido en la red. **Aqui es donde nosotros trabajaremos habitualmente**

Las principales opciones de configuración de estas secciones son:

| Opción | Descripción | Valor por defecto |
| --- | --- | --- |  
| **read only** | Exportación del recurso en solo lectura. | yes |  
| **writeable** | Exportación del recurso en modo escritura | no |
| **browseable** | Define si se permitirá mostrar este recurso en las listas de recursos compartidos de Windows | yes |
| **path** | Ruta absoluta al recurso | Ninguno. |
| **comment** | Descripción del servicio. | Ninguno. |
| **guest ok** | Define si se permitirá el acceso como usuario invitado. El valor puede ser Yes o No. | no |
| guest account | Usuario que identifica el acceso como invitado. | nobody |
| guest only | Todos los accesos se realizan como invitado | no |
| public | Es un equivalente de guest ok, es decir define si se permitirá el acceso como usuario invitado. El valor puede ser Yes o No. | no |
| force user | Fuerza a que el acceso al recurso se realice como el usuario especificado. | Ninguno |
| force group | Fuerza a que el acceso al recurso se realice como el grupo especificado. | Ninguno. |
| **hosts allow** | Lista de ordenadores desde el que se permite el acceso | Lista vacía (todos los ordenadores). |
| hosts deny | Lista de ordenadores a los que se les deniega el acceso. | Lista vacía (ningún ordenador). |
| printable | Indica si un dispositivo compartido es una impresora. | no |
| **valid users** | Define los usuarios o grupos, que podrán acceder al recurso compartido. Los valores pueden ser nombres de usuarios separados por comas o bien nombres de grupo antecedidos por una @. Ejemplo: fulano, mengano, @administradores | Lista vacía (todos los usuarios). |
| write list | Define los usuarios o grupos, que podrán acceder con permiso de escritura. Los valores pueden ser nombres de usuarios separados por comas o bien nombres de grupo antecedidos por una @. Ejemplo: fulano, mengano, @administradores | Lista vacía (todos los usuarios). |
| **admin users** | Define los usuarios o grupos, que podrán acceder con permisos administrativos para el recurso. Es decir, podrán acceder hacia el recurso realizando todas las operaciones como super-usuarios. | Lista vacía (ningún usuario). |
| **directory mask** | Es lo mismo que directory mode. Define qué permiso en el sistema tendrán los subdirectorios creados dentro del recurso. Ejemplos: 1777 | Definido por sistema | 
| **create mask** | Define que permiso en el sistema tendrán los nuevos archivos creados dentro del recurso. Ejemplo: 0644 | Definido por sistema | 
| follow symlinks | Permite el seguimiento de enlaces simbólicos | Yes |

`read only` y `writeable` se refieren al modo de exportación del recurso, solo que de forma inversa, así el
equivalente de `read only = yes` es `writeable = no`.

> **IMPORTANTE**: A la hora de compartir no solo debemos tener en cuenta los parámetros `read only` y `writeable` para establecer permisos, también **debemos tener en cuenta los permisos de las carpetas compartidas**

### Ejemplos de recursos compartidos

En el siguiente ejemplo, en el cual se exportan los directorios raíz de los usuarios:
```
[homes]
comment = Directorios raiz de los usuarios
browseable = yes
writeable = yes
```

O en este otro ejemplo, en el que se exportan las impresoras conectadas al servidor de SAMBA:

```
[printers]
comment = Impresoras
path = /var/spool/samba
browseable = no
guest ok = no
writeable = no
printable = yes
```

Otro ejemplo, en el que se exporta un directorio temporal para que los usuarios puedan escribir en el mismo, es el siguiente:

```
[tmp]
comment = Espacio temporal de disco
path = /tmp
browseable = yes
read only = no
guest ok = yes
```

Otro ejemplo de carpeta compartida en el que se permite acceso total a todo el mundo.

```
[compartido]
comment = Archivos Compartidos
path = /home/compartido
guest ok = yes
browseable = yes
writeable = yes
create mask = 0777
directory mask = 0777
```

### Crear, editar o eliminar usuarios en Samba

Los usuarios que queremos que tengan acceso al servidor Samba deben estar creados como usuarios en nuestro servidor linux, podemos crear un grupo samba y agregar a ese grupo todos los usuarios que tendrán acceso al servidor samba:

Supongamos que tenemos un usuarios ya creado llamado *sergio* y que lo queremos agregar a los usuarios de Samba, para esto ejecutamos el siguiente comando:

```bash
sudo smbpasswd -a sergio
```
Además : 

```bash
# Todos se ejecutan con sudo
smbpasswd -d nombre_usuario     # Para deshabilitar un usuario
smbpasswd -e nombre_usuario     # Para habilitar un usuario deshabilitado
smbpasswd nombre_usuario        # Para cambiar la contraseña del usuario (ejecutado como root)
smbpasswd -x nombre_usuario     # Para borrar un usuario
```

### Asignar permisos a usuarios

Para darle acceso a usuario concretos a carpetas, tenemos las entradas `valid-users` donde se puede tener un listado separado por comas de usuarios que pueden acceder o de grupos (precedidos por `@`)

```
[carp-juan]
comment = Carpeta para juan
path = /srv/compartido/carp-juan
browseable = yes
read only = no
valid users = juan
```

Recuerda que para que funcionen todo:

  - El usuario debe esta creado para samba y tener una contraseña
  - La carpeta debe existir y tener permisos de acceso adecuados
  - Una vez modificado el fichero `smb.conf` se debe testear y reiniciar el servicio `smbd`