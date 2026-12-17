---
title: Integración con Active Directory usando Winbind
description: Redes híbridas. Linux Server e integración básica con Windows. Unión de Ubuntu Server al dominio y recursos Samba con grupos del Active Directory
---

## Integración de Ubuntu Server con Active Directory

En el apartado anterior montamos los recursos `gestion`, `taller` y `comun` con usuarios y grupos **locales**, creados a mano en el servidor Linux. Funciona, pero en una empresa con dominio no tiene sentido mantener dos listas de usuarios: los empleados de ISCASOX ya tienen su cuenta en el Active Directory.

### Qué vamos a conseguir

Al terminar este apartado, un empleado del departamento de gestión que inicie sesión en cualquier Windows del dominio podrá abrir `\\srvsergio-lnx\gestion` **sin volver a escribir la contraseña**, y no podrá entrar en `taller`. Y todo ello sin crear ningún usuario en el servidor Linux.

<figure markdown="span" align="center">
  ![](./imgs/server/ad-esquema-winbind.png){ width="95%" }
  <figcaption>Un usuario del dominio accede a un recurso del servidor Linux</figcaption>
</figure>

El servidor Linux deja de tener usuarios propios y **pregunta al Active Directory** quién es cada usuario y a qué grupos pertenece.

### Qué hemos hecho ya y qué haremos

| Paso | Dónde lo hicimos | Estado |
|------|------------------|--------|
| Servidor instalado, red fija y DNS del dominio | Instalación y Netplan | Hecho |
| Volumen `lv_empresa` en `/srv/empresa` | LVM | Hecho |
| Recursos `gestion`, `taller` y `comun` con Samba | Apartado anterior (usuarios locales) | Hecho |
| Preparar el Windows Server | Fase 0 | **Ahora** |
| Comprobar nombre, DNS, hora y Kerberos | Fases 1 a 4 | **Ahora** |
| Unir el servidor al dominio | Fases 5 y 6 | **Ahora** |
| Usar los grupos del dominio en los recursos | Fases 7 y 8 | **Ahora** |

### Dos formas de unir Linux al dominio: SSSD y Winbind

En el apartado de Ubuntu Desktop ya unimos un equipo Linux al dominio. Ahora vamos a unir un servidor, pero **con otra herramienta**. Veamos por qué.

Para que Linux entienda los usuarios del Active Directory necesita un "traductor": un servicio que pregunta al controlador de dominio quién es cada usuario, comprueba su contraseña y le asigna un número de usuario de Linux. Hay dos traductores:

| | **SSSD** | **Winbind** |
|-|----------|-------------|
| Qué es | Un servicio de Linux para conectarse a directorios (Active Directory, LDAP...) | Un componente de **Samba** |
| Cómo se une el equipo | `realm join` | `net ads join` |
| Lo usamos en | **Ubuntu Desktop** (apartado anterior del tema) | **Ubuntu Server** (este apartado) |
| Para qué sirve mejor | Que los usuarios del dominio **inicien sesión** en el equipo Linux | Que el equipo Linux **comparta carpetas** con Samba a usuarios del dominio |

**¿Por qué no usamos SSSD también aquí?** Porque nuestro servidor va a compartir carpetas con **Samba**, y Samba, cuando trabaja en un dominio, necesita su propio componente, **Winbind**, para comprobar quién es cada usuario. Desde la versión 4.8 de Samba no se puede usar SSSD en su lugar en un servidor de ficheros miembro del dominio. En el Desktop no compartíamos carpetas, así que SSSD era la opción más sencilla.

!!!note "Resumen"

    - **Equipo de usuario** que solo necesita que la gente inicie sesión con su cuenta del dominio → **SSSD** (`realm join`).
    - **Servidor de ficheros** con Samba → **Winbind** (`net ads join`).

### La escalera de comprobaciones

Igual que en el Desktop, la integración depende de que funcionen, en este orden:

1. **Red**: el servidor llega al controlador de dominio.
2. **DNS**: el servidor encuentra el dominio preguntando al controlador de dominio.
3. **Hora**: los relojes coinciden (Kerberos no tolera diferencias de varios minutos).
4. **Kerberos**: podemos pedir un ticket con un usuario del dominio.
5. **Unión**: el servidor tiene cuenta de equipo en el dominio.
6. **Identidad**: Linux ve los usuarios y grupos del dominio.
7. **Recursos**: Samba usa esos grupos para dar acceso.

Si falla un peldaño, los de arriba fallarán también. Por eso cada fase comprueba un peldaño antes de subir al siguiente.

!!!warning "Regla de oro de este apartado"

    Si una comprobación no da el resultado que se indica, **parad**. No sigáis con la fase siguiente, no probéis comandos al azar y **no repitáis la unión al dominio** varias veces. Restaurad la instantánea anterior o avisad al profesor con la información de diagnóstico del final del apartado.

### Instantáneas de este apartado

| Instantánea | Cuándo se crea |
|-------------|----------------|
| `05-samba-local` | Al terminar el apartado anterior (punto de partida) |
| `06-pre-dominio` | Al final de la Fase 4, con todo comprobado y **antes** de unir al dominio |
| `07-en-dominio` | Al final de la Fase 8, con los recursos funcionando con usuarios del dominio |

### Datos de nuestro entorno

| Dato | Valor en estos apuntes |
|------|------------------------|
| Dominio (DNS) | `domxxx.local` |
| Reino Kerberos | `DOMXXX.LOCAL` (mayúsculas) |
| Nombre corto del dominio (NetBIOS) | `DOMXXX` |
| Controlador de dominio | `srvXXX`, IP `192.168.100.1` |
| Servidor Linux | `srvsergio-lnx`, IP `192.168.100.10` |
| Administrador del dominio | `Administrador` (Windows Server en español) |
| Grupos del dominio | `gGestion`, `gTaller` y `usuarios del dominio` (todos) |
| Usuarios de prueba del dominio | `jbroto` (gestión) y `mmompo` (taller) |

<!-- VERIFICAR (profesor): nombre exacto de los grupos de departamento en el AD (gGestion, gTaller...) -->

!!!note "Mayúsculas y minúsculas"

    Como en el Desktop: el **DNS** no distingue mayúsculas (`domxxx.local`), pero el **reino Kerberos** se escribe siempre en mayúsculas (`DOMXXX.LOCAL`).

---

## Fase 0. Preparación del Windows Server

Todo esto se hace en el **Windows Server**. Es la causa más frecuente de los problemas de este apartado, así que no os la saltéis.

!!!warning "Antes de tocar nada: instantánea del Windows Server"

    En esta fase cambiamos el DNS y el registro del controlador de dominio. Apagad el Windows Server y cread una instantánea, por ejemplo `ws-pre-linux`. Si algo sale mal, podremos volver a este punto.

**0.1. El dominio solo se resuelve a la IP de la red interna.** El Windows Server tiene dos tarjetas: la de la red interna (`192.168.100.1`) y la de NAT de VirtualBox (normalmente `10.0.2.15`, y una IPv6 que empieza por `fd17:`). Si el DNS devuelve también la IP de la NAT para el nombre del dominio, el servidor Linux unas veces llegará al controlador de dominio y otras no.

Lo comprobamos primero en PowerShell:

```powershell
Resolve-DnsName domxxx.local -DnsOnly -Server 192.168.100.1
```

Si solo aparece `192.168.100.1`, pasad al punto 0.2. Si aparece también `10.0.2.15` (o un registro `AAAA` con una IPv6), hay que corregirlo.

!!!note "Por qué no basta con borrar el registro"

    El registro `(igual que la carpeta principal)` del dominio no lo crea la tarjeta de red, sino el servicio **Netlogon** del controlador de dominio, que publica en el DNS **todas** las IP del servidor. Si lo borramos sin más, Netlogon lo vuelve a crear al poco tiempo o al reiniciar. Por eso primero le decimos a Netlogon que no lo registre, y después ponemos nosotros el registro correcto de forma fija.

Hacemos los pasos **en este orden**. Los pasos 3 a 7 se hacen en **PowerShell abierto como administrador**. Los comandos se pueden repetir sin problema: si un registro no existe, simplemente no hacen nada.

1. **Que la tarjeta NAT no se registre en el DNS.** En las propiedades de la **tarjeta NAT**: **Protocolo de Internet versión 4** → **Propiedades** → **Opciones avanzadas** → pestaña **DNS** → desmarcad **Registrar en DNS las direcciones de esta conexión**.

2. **Que el DNS solo escuche en la red interna.** En el **Administrador de DNS**, clic derecho sobre el servidor → **Propiedades** → pestaña **Interfaces** → **Solo las siguientes direcciones IP** → dejad marcada solo `192.168.100.1`.

    <figure markdown="span" align="center">
      ![](./imgs/server/correccionDNS.png){ width="80%" }
      <figcaption>El DNS escucha solo en la IP de la red interna</figcaption>
    </figure>

3. **Datos de vuestro entorno.** Guardamos en dos variables el nombre del dominio (sustituid `domxxx.local` por el vuestro) y la IP buena del servidor. Las usaremos en los pasos siguientes, así que no cerréis la ventana de PowerShell:

    ```powershell
    $zona = "domxxx.local"
    $ip   = "192.168.100.1"
    ```

4. **Que Netlogon no vuelva a registrar las IP del dominio ni del catálogo global:**

    ```powershell
    New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Services\Netlogon\Parameters" `
      -Name DnsAvoidRegisterRecords -PropertyType MultiString `
      -Value "LdapIpAddress","GcIpAddress" -Force
    ```

    `LdapIpAddress` es el registro con el nombre del dominio (`domxxx.local`) y `GcIpAddress`, el del catálogo global (`gc._msdcs.domxxx.local`). A partir de ahora esos dos registros los mantenemos nosotros.

5. **Registro del dominio, en la zona `domxxx.local`.** Borramos todos los registros `A` y `AAAA` del propio dominio (`@`, que en la consola aparece como `(igual que la carpeta principal)`) y creamos uno solo, fijo, con la IP buena:

    ```powershell
    Get-DnsServerResourceRecord -ZoneName $zona -Name "@" -RRType A -ErrorAction SilentlyContinue |
      Remove-DnsServerResourceRecord -ZoneName $zona -Force
    Get-DnsServerResourceRecord -ZoneName $zona -Name "@" -RRType AAAA -ErrorAction SilentlyContinue |
      Remove-DnsServerResourceRecord -ZoneName $zona -Force
    Add-DnsServerResourceRecordA -ZoneName $zona -Name "@" -IPv4Address $ip
    ```

6. **Registro del catálogo global, en la zona `_msdcs.domxxx.local`.** Es **otra zona** distinta, no la del paso anterior. Hacemos lo mismo con el registro `gc`:

    ```powershell
    $msdcs = "_msdcs.$zona"
    Get-DnsServerResourceRecord -ZoneName $msdcs -Name "gc" -RRType A -ErrorAction SilentlyContinue |
      Remove-DnsServerResourceRecord -ZoneName $msdcs -Force
    Get-DnsServerResourceRecord -ZoneName $msdcs -Name "gc" -RRType AAAA -ErrorAction SilentlyContinue |
      Remove-DnsServerResourceRecord -ZoneName $msdcs -Force
    Add-DnsServerResourceRecordA -ZoneName $msdcs -Name "gc" -IPv4Address $ip
    ```

7. **Reiniciar Netlogon y vaciar las cachés:**

    ```powershell
    Restart-Service Netlogon
    Clear-DnsServerCache -Force
    Clear-DnsClientCache
    ```

Comprobamos el resultado, en la misma ventana de PowerShell:

```powershell
Resolve-DnsName $zona -DnsOnly -Server $ip
Resolve-DnsName "gc._msdcs.$zona" -DnsOnly -Server $ip
```

!!!success "Resultado esperado"

    Las dos consultas devuelven **solo** `192.168.100.1`, sin ningún registro `AAAA`.

    <figure markdown="span" align="center">
      ![](./imgs/server/correccionDNS_resuelto.png){ width="80%" }
      <figcaption>El DNS escucha solo en la IP de la red interna</figcaption>
    </figure>

!!!failure "Si sigue apareciendo la IP de la NAT"

    - Comprobad que el valor del paso 4 está creado: `Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\Netlogon\Parameters" -Name DnsAvoidRegisterRecords`.
    - Repetid los pasos 5, 6 y 7: se pueden ejecutar varias veces.
    - Si la consulta falla porque no encuentra la zona, revisad el nombre que pusisteis en `$zona` (paso 3).

<!-- VERIFICAR (profesor): que tras un reinicio completo del Windows Server no reaparecen ni el A ni el AAAA de la NAT (en @ y en gc._msdcs) -->

**0.2. El DNS tiene un reenviador a Internet** (lo configuramos para el Desktop). El servidor Linux usará solo el DNS del Windows Server, así que necesitamos el reenviador para instalar paquetes.

**0.3. Existen los grupos y los usuarios de ISCASOX.** Son los que creamos en el tema de Windows Server. En **Usuarios y equipos de Active Directory** comprobad que:

- `jbroto` (Jorge Broto) pertenece al grupo `gGestion`.
- `mmompo` (María Mompó) pertenece al grupo `gTaller`.
- Conocéis la contraseña de los dos.

Usaremos estos dos empleados para las pruebas; el resto del departamento funcionará igual.

**0.4. No existe ya un equipo `SRVSERGIO-LNX`** en el contenedor **Computers** (de un intento anterior). Si existe, eliminadlo.

**0.5. Anotad la hora del servidor** (`Get-Date` en PowerShell). La compararemos en la Fase 2.

---

## Fase 1. Partir de los recursos locales

Arrancamos el servidor desde la instantánea `05-samba-local` y comprobamos que los recursos siguen funcionando:

```bash
testparm -s 2>/dev/null | grep '^\['
ls -l /srv/empresa/
```

!!!success "Resultado esperado"

    Aparecen los recursos `[gestion]`, `[taller]` y `[comun]`, y las tres carpetas en `/srv/empresa`.

    <figure markdown="span" align="center">
      ![](./imgs/server/recursos-locales-lnx.png){ width="70%" }
      <figcaption>Los recursos que tenemos compartidos en nuestro servidor Ubuntu</figcaption>
    </figure>


### Pasamos de usuarios locales a usuarios del dominio

En el apartado anterior creamos en el servidor dos usuarios genéricos, `ana` y `luis`, y tres grupos locales. Nos sirvieron para comprobar que Samba funciona. Ahora damos el salto: **las carpetas se quedan, pero quien entra en ellas serán los empleados reales de ISCASOX**, con su cuenta del dominio.

| | Apartado anterior | Este apartado |
|-|-------------------|---------------|
| Usuarios | `ana`, `luis` (locales, creados con `useradd` y `smbpasswd`) | `jbroto`, `mmompo`... (del dominio) |
| Grupos | `gestion`, `taller`, `empleados` (locales) | `gGestion`, `gTaller`, `usuarios del dominio` (del dominio) |
| Carpetas `/srv/empresa/...` | Se crearon | **Se conservan**, con sus archivos |
| Contraseña | La de Samba de cada usuario | La del dominio (Windows no la vuelve a pedir) |

Por eso empezamos **borrando los usuarios y grupos locales**. No borramos las carpetas.

```bash
sudo smbpasswd -x ana
sudo smbpasswd -x luis
sudo userdel ana
sudo userdel luis
sudo groupdel gestion
sudo groupdel taller
sudo groupdel empleados
```

Comprobamos:

```bash
getent passwd ana luis
getent group gestion taller empleados
sudo pdbedit -L
ls -l /srv/empresa/
```

!!!success "Resultado esperado"

    - Los tres primeros comandos no devuelven nada: ya no hay usuarios ni grupos locales de Samba.
    - Las carpetas `gestion`, `taller` y `comun` siguen ahí, pero en la columna del grupo muestran un **número** en lugar de un nombre: es el identificador del grupo que hemos borrado. Las asignaremos a los grupos del dominio en la Fase 8.

---

## Fase 2. Nombre, DNS y hora

### 2.1. Nombre completo del servidor

Fijamos el nombre completo (FQDN) del servidor. Editamos `/etc/hosts`:

```bash
sudo nano /etc/hosts
```

Sustituimos la línea que empieza por `127.0.1.1` por esta, con la **IP real** del servidor:

```
192.168.100.10  srvsergio-lnx.domxxx.local  srvsergio-lnx
```

Comprobamos:

```bash
hostname
hostname -f
```

!!!success "Resultado esperado"

    ```
    srvsergio-lnx
    srvsergio-lnx.domxxx.local
    ```

### 2.2. DNS

```bash
resolvectl dns
getent hosts srvXXX.domxxx.local
resolvectl query --type=SRV _ldap._tcp.domxxx.local
```

!!!success "Resultado esperado"

    - `resolvectl dns` muestra **solo** `192.168.100.1` en `enp0s3` (y nada en `enp0s8`).
    - `getent hosts` devuelve `192.168.100.1 srvXXX.domxxx.local`.
    - La consulta SRV devuelve el nombre del controlador de dominio.

    <figure markdown="span" align="center">
      ![](./imgs/server/verificandoDNS_lnx.png){ width="70%" }
      <figcaption>Verificamos DNS correctos</figcaption>
    </figure>

!!!failure "Si no coincide"

    No sigáis. Si aparece otro DNS, revisad el apartado de Netplan. Si el nombre del controlador se resuelve a la IP de la NAT, revisad la Fase 0.1 y vaciad la caché con `sudo resolvectl flush-caches`.

### 2.3. Hora

```bash
date
timedatectl | grep -E "synchronized|NTP service"
```

Comparad con la hora del servidor que anotasteis en la Fase 0. Debe haber una diferencia de **segundos**.

!!!tip "Si hay más de un minuto de diferencia"

    Hacemos que el servidor sincronice su hora con el controlador de dominio, igual que en el Desktop:

    ```bash
    sudo mkdir -p /etc/systemd/timesyncd.conf.d
    printf "[Time]\nNTP=192.168.100.1\n" | sudo tee /etc/systemd/timesyncd.conf.d/dominio.conf
    sudo systemctl restart systemd-timesyncd
    timedatectl timesync-status
    ```

---

## Fase 3. Instalar los paquetes

```bash
sudo apt update
sudo apt install -y winbind libnss-winbind krb5-user
```

Durante la instalación de `krb5-user` puede preguntar por el reino predeterminado (*Default Kerberos version 5 realm*): escribimos `DOMXXX.LOCAL` en mayúsculas. Si hace más preguntas (servidores Kerberos y servidor administrativo), respondemos `srvXXX.domxxx.local`. Según la versión, puede no preguntar nada.

Qué hace cada paquete:

- `winbind`: el servicio que consulta al dominio los usuarios y grupos.
- `libnss-winbind`: hace que Linux pueda usar esos usuarios y grupos (en `id`, `ls`, `chgrp`...).
- `krb5-user`: herramientas Kerberos (`kinit`, `klist`), para comprobar el peldaño 4.

`samba` ya lo instalamos en el apartado anterior.

Ahora comprobamos que Linux consultará a Winbind los usuarios y grupos:

```bash
grep -E '^(passwd|group):' /etc/nsswitch.conf
```

!!!success "Resultado esperado"

    Las dos líneas terminan en `winbind`, por ejemplo:

    ```
    passwd:         files systemd winbind
    group:          files systemd winbind
    ```

!!!failure "Si no aparece `winbind`"

    Editad `/etc/nsswitch.conf` (`sudo nano /etc/nsswitch.conf`) y añadid ` winbind` **al final** de las líneas `passwd:` y `group:`. No toquéis el resto de líneas.

<!-- VERIFICAR (profesor): si en 26.04 libnss-winbind añade winbind a nsswitch.conf al instalarse -->

---

## Fase 4. Comprobar Kerberos

Pedimos un ticket Kerberos con el administrador del dominio:

```bash
kinit administrador@DOMXXX.LOCAL
klist
```

!!!success "Resultado esperado"

    `kinit` pide la contraseña y no muestra nada más. `klist` muestra un ticket para `krbtgt/DOMXXX.LOCAL@DOMXXX.LOCAL`.

    <figure markdown="span" align="center">
      ![](./imgs/server/comprobando-kerberos.png){ width="70%" }
      <figcaption>Comprobamos kerberos</figcaption>
    </figure>



!!!failure "Si `kinit` falla"

    - `Clock skew too great`: hora (Fase 2.3).
    - `Cannot find KDC for realm`: reino mal escrito o DNS (Fase 2.2).
    - `Preauthentication failed`: contraseña incorrecta.

Borramos el ticket, que ya no necesitamos:

```bash
kdestroy
```

### 4.1. Instantánea

Apagamos (`sudo poweroff`) y creamos la instantánea `06-pre-dominio`. Si la unión al dominio sale mal, volveremos aquí.

---

## Fase 5. Configurar Samba como miembro del dominio

Hasta ahora Samba funcionaba como servidor independiente. Vamos a sustituir su configuración por la de **miembro del dominio**. Guardamos la del apartado anterior, por si queremos consultarla:

```bash
sudo mv /etc/samba/smb.conf /etc/samba/smb.conf.local
sudo nano /etc/samba/smb.conf
```

El fichero estará vacío. Escribimos esta configuración completa, sustituyendo `DOMXXX` por el nombre de vuestro dominio:

```ini
[global]
   workgroup = DOMXXX
   realm = DOMXXX.LOCAL
   security = ADS

   # Traducción de usuarios y grupos del dominio a identificadores de Linux
   idmap config * : backend = tdb
   idmap config * : range = 3000-7999
   idmap config DOMXXX : backend = rid
   idmap config DOMXXX : range = 10000-999999

   # Usuarios del dominio sin el prefijo DOMXXX\
   winbind use default domain = yes
   winbind refresh tickets = yes

   # Los usuarios del dominio no inician sesión en el servidor
   template shell = /usr/sbin/nologin

[gestion]
   comment = Departamento de gestión
   path = /srv/empresa/gestion
   read only = no
   valid users = @gGestion
   create mask = 0660
   directory mask = 2770

[taller]
   comment = Departamento de taller
   path = /srv/empresa/taller
   read only = no
   valid users = @gTaller
   create mask = 0660
   directory mask = 2770

[comun]
   comment = Documentos comunes de ISCASOX
   path = /srv/empresa/comun
   read only = no
   valid users = @"usuarios del dominio"
   create mask = 0660
   directory mask = 2770
```

!!!note "Qué ha cambiado respecto al apartado anterior"

    **Sección `[global]`**:

    - `workgroup`: nombre corto (NetBIOS) del dominio.
    - `realm`: nombre del dominio en mayúsculas.
    - `security = ADS`: los usuarios se autentican contra el Active Directory.
    - `idmap config`: Linux identifica a usuarios y grupos con números (UID y GID) y el dominio con SID. Estas líneas indican cómo se traduce uno en otro. El método `rid` calcula el número a partir del SID, así que **un mismo usuario tendrá siempre el mismo UID**.
    - `winbind use default domain = yes`: podemos escribir `jbroto` en lugar de `DOMXXX\jbroto`.
    - `winbind refresh tickets = yes`: renueva los tickets Kerberos.

    **Recursos**: son los mismos. Solo cambia `valid users`, que ahora usa grupos del dominio. Como `usuarios del dominio` tiene espacios, va entre comillas.

!!!note "Lo que hemos quitado de la versión anterior de estos apuntes"

    `winbind enum users` y `winbind enum groups` hacen que el servidor descargue la lista completa de usuarios y grupos del dominio. No son necesarias para dar acceso y el propio Samba desaconseja activarlas, porque ralentizan el servidor. Tampoco usamos `password server` ni `bind interfaces only`.

Comprobamos la sintaxis:

```bash
testparm -s
```

!!!success "Resultado esperado"

    `Loaded services file OK.`, con el rol `ROLE_DOMAIN_MEMBER` y los tres recursos.

---

## Fase 6. Unir el servidor al dominio

```bash
sudo net ads join -U administrador
```

Nos pide la contraseña del administrador del dominio.

<figure markdown="span" align="center">
  ![](./imgs/server/ad-net-ads-join.png){ width="80%" }
  <figcaption>Unión del servidor Linux al dominio</figcaption>
</figure>

!!!success "Resultado esperado"

    Un mensaje del tipo `Joined 'SRVSERGIO-LNX' to dns domain 'domxxx.local'`.

<!-- VERIFICAR (profesor): si net ads join muestra algún aviso de actualización DNS ("DNS update failed") y si, aun así, se crea el registro A de srvsergio-lnx en el DNS -->

!!!failure "Si la unión falla"

    **No repitáis el comando varias veces.** Leed el error completo:

    - `Message stream modified`: es el mismo error que puede aparecer en el Desktop con Windows Server 2025. Seguid la solución alternativa de la sección de resolución de problemas del apartado de Ubuntu Desktop y Active Directory, cambiando `PCXXX-UBUNTU` por `SRVSERGIO-LNX`.
    - Errores de DNS o de KDC: volved a la Fase 2.
    - Contraseña o permisos: comprobad el usuario y que no existe ya el equipo en **Computers** (Fase 0.4).

    Si no lo conseguís, restaurad `06-pre-dominio`.

Arrancamos Winbind y reiniciamos Samba, y los dejamos habilitados para que arranquen siempre:

```bash
sudo systemctl enable --now winbind
sudo systemctl restart smbd winbind
```

Comprobamos la unión:

```bash
sudo net ads testjoin
sudo wbinfo -t
```

!!!success "Resultado esperado"

    - `net ads testjoin`: `Join is OK`.
    - `wbinfo -t`: `checking the trust secret ... succeeded`.

Comprobamos también desde el **Windows Server**: en **Usuarios y equipos de Active Directory**, contenedor **Computers**, debe aparecer `SRVSERGIO-LNX`.

---

## Fase 7. Comprobar la identidad de los usuarios del dominio

```bash
wbinfo -u | head
wbinfo -g | head
id jbroto
getent group gGestion
```

!!!success "Resultado esperado"

    - `wbinfo -u` y `wbinfo -g` listan usuarios y grupos del dominio.
    - `id jbroto` muestra un UID a partir de 10000 y, entre sus grupos, `ggestion` y `usuarios del dominio`.
    - `getent group gGestion` devuelve una línea con el grupo y un GID a partir de 10000.

    <figure markdown="span" align="center">
    ![](./imgs/server/comprobar-identidad-ad.png){ width="80%" }
    <figcaption>Comprobar identidad de usuarios</figcaption>
    </figure>


!!!failure "Si no coincide"

    - `wbinfo -u` falla: Winbind no está arrancado o la unión no es correcta. Revisad `sudo systemctl status winbind` y repetid las comprobaciones de la Fase 6.
    - `wbinfo` funciona pero `id jbroto` dice *no such user*: falta `winbind` en `/etc/nsswitch.conf` (Fase 3).
    - `id jbroto` muestra un UID bajo (1001...) o no muestra grupos del dominio: existe un usuario local con ese nombre. Borradlo con `sudo userdel jbroto`.

---

## Fase 8. Los recursos con grupos del dominio

Las carpetas siguen teniendo como grupo el número de los grupos locales que borramos. Les asignamos los grupos del dominio:

```bash
sudo chgrp -R gGestion /srv/empresa/gestion
sudo chgrp -R gTaller /srv/empresa/taller
sudo chgrp -R "usuarios del dominio" /srv/empresa/comun
ls -l /srv/empresa/
```

!!!success "Resultado esperado"

    Cada carpeta muestra su grupo del dominio y los permisos `drwxrws---` del apartado anterior (no hace falta repetir el `chmod`).

Probamos primero desde el propio servidor, como en el apartado anterior. Ahora la contraseña es **la del dominio**:

```bash
smbclient //localhost/gestion -U jbroto -c 'mkdir prueba-dominio; ls'
smbclient //localhost/gestion -U mmompo -c 'ls'
```

!!!success "Resultado esperado"

    `jbroto` crea la carpeta `prueba-dominio`; `mmompo` recibe `NT_STATUS_ACCESS_DENIED`.

**Desde Windows.** En un Windows 11 **unido al dominio**, iniciamos sesión como `jbroto` y abrimos en el Explorador:

```
\\srvsergio-lnx
```

<!-- CAPTURA: Explorador de Windows, sesión de jbroto del dominio, en \\srvsergio-lnx, con los recursos comun, gestion y taller y dentro de gestion la carpeta prueba-dominio -->
!!!warning "PENDIENTE (profesor): captura `ad-windows-recursos.png`"

    Falta hacer esta captura y guardarla en `imgs/server/`. Borrad este aviso al ponerla.

<figure markdown="span" align="center">
  ![](./imgs/server/ad-windows-recursos.png){ width="80%" }
  <figcaption>Recursos del servidor Linux con un usuario del dominio</figcaption>
</figure>

!!!success "Resultado esperado"

    - **No pide credenciales**: Windows usa las de la sesión de `jbroto`.
    - `jbroto` entra y escribe en `gestion` y en `comun`.
    - `jbroto` no puede entrar en `taller`.
    - Cerrando sesión y entrando como `mmompo`, ocurre lo contrario.

!!!failure "Si Windows pide credenciales o no encuentra el servidor"

    - **No encuentra `\\srvsergio-lnx`**: el nombre no está en el DNS. Probad con `\\192.168.100.10`. Si así funciona, cread en el DNS del Windows Server un registro **A** `srvsergio-lnx` → `192.168.100.10`.
    - **Pide credenciales**: el usuario no está en el grupo correcto, o Windows recuerda una conexión anterior con un usuario local. Ejecutad `net use * /delete /y` en Windows, o cerrad sesión y volved a entrar.

### Instantánea

Apagamos (`sudo poweroff`) y creamos la instantánea `07-en-dominio`, con la descripción `srvsergio-lnx en el dominio, recursos con gGestion, gTaller y usuarios del dominio`.

---

## Resolución de problemas

| Síntoma | Peldaño | Qué hacer |
|---------|---------|-----------|
| El dominio se resuelve a `10.0.2.15` | DNS | Fase 0.1 en el Windows Server; `sudo resolvectl flush-caches` |
| `kinit`: *Clock skew too great* | Hora | Fase 2.3 |
| `kinit`: *Cannot find KDC for realm* | DNS / reino | Reino en mayúsculas; un único DNS |
| `net ads join`: *Message stream modified* | Unión | Solución alternativa del apartado del Desktop |
| `wbinfo -t` falla | Unión | `sudo systemctl restart winbind`; si sigue, restaurar `06-pre-dominio` |
| `id jbroto` no encuentra el usuario | Identidad | `winbind` en `/etc/nsswitch.conf` |
| `smbclient` con `jbroto`: *NT_STATUS_LOGON_FAILURE* | Identidad | Contraseña del dominio; `sudo systemctl status winbind` |
| `jbroto` entra pero no puede escribir | Permisos | `ls -l /srv/empresa/` (grupo y `drwxrws---`) |

## Qué copiar cuando pidáis ayuda

```bash
hostname -f
ip -4 -br addr
resolvectl dns
date
sudo net ads testjoin
wbinfo -t
id jbroto
testparm -s 2>/dev/null | head -20
sudo journalctl -u winbind -u smbd -n 40 --no-pager
```

Indicad también **en qué fase estáis** y **qué comando falló**, copiando el mensaje de error completo.

---

## Ampliación: gestionar los permisos desde Windows

<!-- VERIFICAR (profesor): esta ampliación no está probada en nuestro entorno. Probar en VM limpia (desde 07-en-dominio) antes de dejarla en los apuntes o quitarla. -->

En esta práctica los permisos se gestionan **desde Linux** (`chgrp`, `chmod`). Samba también permite que se gestionen desde la pestaña **Seguridad** de Windows, guardando las ACL de Windows en el sistema de archivos de Linux. Requiere, entre otras cosas, el módulo `vfs objects = acl_xattr` en los recursos y conceder a los administradores del dominio el privilegio `SeDiskOperatorPrivilege` (`net rpc rights grant`). Es una configuración más delicada y no mezcla bien con los permisos que hemos puesto desde Linux, por lo que la dejamos como ampliación.
