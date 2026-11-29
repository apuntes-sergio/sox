---
title: Configuración de directivas comunes
description:  Gestión del dominio en Windows Server. Configuración de directivas comunes
---


En esta sección veremos las configuraciones más habituales que se aplican mediante GPO en entornos empresariales. Cada configuración incluirá la ruta dentro del Editor de directivas y ejemplos prácticos.

## Estructura del Editor de directivas de grupo

Antes de comenzar, es importante conocer las dos secciones principales:

### Configuración del equipo (Computer Configuration)

* Se aplica a los **ordenadores**, independientemente del usuario que inicie sesión
* Se procesa durante el **arranque** del sistema y cada 90 minutos (aprox.) en segundo plano
* Afecta a todos los usuarios que utilicen ese equipo

**Subsecciones principales:**

* **Directivas → Configuración de software**: Instalación de aplicaciones
* **Directivas → Configuración de Windows**: Seguridad, scripts, redirección
* **Directivas → Plantillas administrativas**: Configuraciones del sistema operativo
* **Preferencias**: Configuraciones que se escriben una vez y permanecen (unidades de red, impresoras, accesos directos, registro...)

### Configuración de usuario (User Configuration)

* Se aplica a los **usuarios**, independientemente del equipo donde inicien sesión
* Se procesa durante el **inicio de sesión** y cada 90 minutos (aprox.) en segundo plano
* Las configuraciones "siguen" al usuario

**Subsecciones principales:**

* **Directivas → Configuración de software**: Instalación de aplicaciones para el usuario
* **Directivas → Configuración de Windows**: Scripts, redirección de carpetas
* **Directivas → Plantillas administrativas**: Configuraciones de escritorio y aplicaciones
* **Preferencias**: Unidades de red, impresoras, accesos directos, archivos, registro...

<figure markdown="span" align="center">
    ![](./imgs/directivas/editor_directiva_grupo_2.png){ width="70%" }
    <figcaption>Editor de directivas de grupo.</figcaption>
</figure>

!!! tip "¿Equipo o Usuario?"
    * Si la configuración debe aplicarse **independientemente de quién inicie sesión** → Configuración del equipo
    * Si la configuración debe **seguir al usuario** en cualquier equipo → Configuración de usuario

---


## Configuración de directivas comunes

### Directivas predeterminadas del dominio

Al crear un dominio de Active Directory, se generan automáticamente **dos GPO predeterminadas** con configuraciones de seguridad esenciales. Es importante conocerlas antes de crear nuevas directivas.

#### Default Domain Policy

La **Default Domain Policy** es una GPO vinculada automáticamente a la raíz del dominio y, por herencia, se aplica a todos los usuarios y equipos del dominio, **incluidos los controladores de dominio** (la OU *Domain Controllers* también hereda del dominio).

**Propósito:** Contiene las configuraciones de seguridad básicas a nivel de dominio, principalmente:

* **Directivas de contraseñas**: Longitud mínima, complejidad, vigencia
* **Directivas de bloqueo de cuentas**: Umbral de bloqueos, duración
* **Directivas Kerberos**: Configuración de autenticación del dominio

**¿Qué configuraciones incluye por defecto?**

| Directiva | Valor predeterminado |
|-----------|---------------------|
| Longitud mínima de contraseña | 7 caracteres |
| Vigencia máxima de contraseña | 42 días |
| Vigencia mínima de contraseña | 1 día |
| Requisitos de complejidad | Habilitada |
| Historial de contraseñas | 24 contraseñas |
| Umbral de bloqueo de cuenta | 0 (las cuentas no se bloquean nunca) |

!!!tip "**Buenas prácticas:**"

    * ✅ **Editar esta GPO** para ajustar políticas de contraseña según requisitos de la organización
    * ✅ **No eliminarla nunca**: Es crítica para el funcionamiento del dominio
    * ⚠️ **No añadir configuraciones no relacionadas con seguridad de cuentas**: Crea GPO específicas para otras configuraciones
    * ✅ **Realizar copias de seguridad** antes de modificarla

<figure markdown="span" align="center">
    ![](./imgs/directivas/default_domain_policy.png){ width="85%" }
    <figcaption>Editor de directivas de grupo.</figcaption>
</figure>

!!! warning "Modificar con cuidado"
    Esta GPO afecta a **todos los usuarios del dominio**. Cambios incorrectos en políticas de contraseña o Kerberos pueden bloquear el acceso a todo el dominio.


#### Default Domain Controllers Policy

La **Default Domain Controllers Policy** es una GPO vinculada automáticamente a la OU **"Domain Controllers"** y se aplica únicamente a los controladores de dominio.

**Propósito:** Contiene configuraciones de seguridad específicas para proteger los controladores de dominio, incluyendo:

* **Asignación de derechos de usuario**: Quién puede iniciar sesión localmente, hacer copias de seguridad, etc.
* **Directivas de auditoría**: Registro de eventos de seguridad en los DC
* **Opciones de seguridad**: Configuraciones especiales para servicios de dominio

**¿Qué configuraciones incluye?**

* Permisos para iniciar sesión en los controladores de dominio
* Derechos de copia de seguridad de archivos y directorios
* Configuración de auditoría de acceso a objetos de AD
* Restricciones de seguridad del protocolo LDAP

**¿Dónde se aplica?**

```
Dominio: empresa.local
└── Domain Controllers (OU)
    ├── DC01 (Controlador de dominio)
    └── DC02 (Controlador de dominio)

    ↑ Default Domain Controllers Policy se aplica aquí
```

!!!tip "**Buenas prácticas:**"

    * ✅ **No eliminarla nunca**: Esencial para la seguridad de los DC
    * ✅ **Editar solo para reforzar seguridad**: Añadir más auditoría, restricciones de acceso
    * ⚠️ **No añadir configuraciones de usuario**: Los DC no deben usarse como estaciones de trabajo
    * ✅ **Mantener respaldos actualizados**

<figure markdown="span" align="center">
    ![](./imgs/directivas/default_domain_controller_policy.png){ width="85%" }
    <figcaption>Editor de directivas de grupo.</figcaption>
</figure>

!!! danger "Crítico"
    Los controladores de dominio son el núcleo de Active Directory. Modificaciones incorrectas en esta GPO pueden comprometer la seguridad de todo el dominio o impedir que los DC funcionen correctamente.




#### Comparación entre ambas directivas

| Característica | Default Domain Policy | Default Domain Controllers Policy |
|----------------|----------------------|----------------------------------|
| **Ámbito** | Todo el dominio | Solo controladores de dominio |
| **Ubicación** | Vinculada a la raíz del dominio | Vinculada a OU "Domain Controllers" |
| **Contenido principal** | Políticas de contraseñas y cuentas | Derechos de usuario y auditoría |
| **Se puede eliminar** | ❌ NO (crítica) | ❌ NO (crítica) |
| **Se puede modificar** | ✅ Sí (con cuidado) | ✅ Sí (con cuidado) |
| **Afecta a usuarios** | ✅ Sí | ❌ No (solo equipos DC) |



#### ¿Crear GPO nuevas o modificar las predeterminadas?

**Recomendación general:**

Para la mayoría de las configuraciones, es mejor **crear GPO nuevas** específicas en lugar de modificar las predeterminadas.

**Cuándo modificar las predeterminadas:**

* ✅ **Default Domain Policy**: Para cambiar políticas de contraseñas y bloqueo de cuentas
* ✅ **Default Domain Controllers Policy**: Para reforzar auditoría y seguridad de los DC

**Cuándo crear GPO nuevas:**

* ✅ Configuraciones de escritorio y entorno de usuario
* ✅ Instalación de software
* ✅ Redirección de carpetas
* ✅ Restricciones de aplicaciones
* ✅ Scripts de inicio/cierre
* ✅ Configuraciones específicas de departamentos

!!! tip "Organización recomendada"
    Estructura sugerida de GPO:

    * **Default Domain Policy**: Solo políticas de contraseñas/cuentas
    * **SEC-Seguridad-Base**: Auditoría, firewall, antivirus
    * **CONFIG-Escritorio-Corporativo**: Fondo, restricciones UI
    * **SOFT-Aplicaciones-Departamento**: Instalación de software específico
    * **REDIR-Carpetas-Usuarios**: Redirección de carpetas



#### Restaurar directivas predeterminadas

Si accidentalmente se modifican o eliminan las directivas predeterminadas, se pueden restaurar:

**Usando dcgpofix (desde el DC):**

1. Abrir **CMD o PowerShell** como administrador en el controlador de dominio
2. Ejecutar:

```cmd
dcgpofix /ignoreschema /target:domain
```

Esto restaura la **Default Domain Policy**

```cmd
dcgpofix /ignoreschema /target:dc
```

Esto restaura la **Default Domain Controllers Policy**

```cmd
dcgpofix /ignoreschema /target:both
```

Esto restaura **ambas** directivas

!!! danger "Precaución con dcgpofix"
    `dcgpofix` sobrescribe completamente las GPO predeterminadas con sus valores de fábrica. **Perderás todas las modificaciones** que hayas hecho. Úsalo solo como último recurso.

**Alternativa: Restaurar desde copia de seguridad**

Si realizaste copias de seguridad previas (recomendado):

1. GPMC → Clic derecho sobre la GPO
2. **"Restaurar desde copia de seguridad..."**
3. Seleccionar la copia adecuada


### Directivas de seguridad personalizadas

Una vez comprendidas las directivas predeterminadas, procedemos a configurar directivas personalizadas según las necesidades de la organización.

Las directivas de seguridad son fundamentales para proteger el entorno de red.

#### 1. Directivas de contraseñas

Controlan los requisitos de las contraseñas de los usuarios del dominio.

**Ubicación:**
```
Configuración del equipo
└── Directivas
    └── Configuración de Windows
        └── Configuración de seguridad
            └── Directivas de cuenta
                └── Directiva de contraseñas
```

**Configuraciones principales:**

| Directiva | Descripción | Valor recomendado |
|-----------|-------------|-------------------|
| **Exigir el historial de contraseñas** | Número de contraseñas anteriores que no se pueden reutilizar | 24 contraseñas |
| **Vigencia máxima de la contraseña** | Días antes de que expire | 0 (sin caducidad) o un valor alto, ver nota |
| **Vigencia mínima de la contraseña** | Días antes de poder cambiarla | 1 día |
| **Longitud mínima de la contraseña** | Caracteres mínimos | 14 caracteres (máximo configurable por defecto) |
| **Debe cumplir los requisitos de complejidad** | Mayúsculas, minúsculas, números, símbolos | Habilitada |
| **Almacenar contraseñas con cifrado reversible** | Almacenamiento inseguro | Deshabilitada |

**Ejemplo práctico: Política de contraseñas robusta**

1. Editar una GPO vinculada al dominio (afecta a todos los usuarios)
2. Navegar a la ruta de directivas de contraseñas
3. Configurar:
    * Longitud mínima: **12 caracteres**
    * Vigencia máxima: **0** (sin caducidad) o la que exija la organización
    * Requisitos de complejidad: **Habilitada**
    * Historial: **24 contraseñas**

<figure markdown="span" align="center">
    ![](./imgs/directivas/directiva_contrasenya.png){ width="85%" }
    <figcaption>Panel del Editor mostrando las directivas de contraseñas con los valores configurados en la columna "Configuración de directiva"</figcaption>
</figure>

!!! danger "Las directivas de cuenta del dominio solo funcionan vinculadas al DOMINIO"
    La directiva de contraseñas y de bloqueo de las **cuentas de dominio** solo se toma de las GPO **vinculadas a la raíz del dominio** (normalmente la *Default Domain Policy*). Si se configura en una GPO vinculada a una **OU**, **no afecta a las cuentas de dominio** de esa OU: solo cambia la directiva de las **cuentas locales** de los equipos que estén en ella.

    Si varias GPO vinculadas al dominio configuran contraseñas, gana la de mayor prioridad (orden de vínculo 1). Lo recomendable es configurarlo en **una sola**.

!!! info "¿Y si necesito políticas distintas para distintos grupos?"
    Para eso existen las **directivas de contraseña específicas** (*Fine-Grained Password Policies*, FGPP), que se crean desde el **Centro de administración de Active Directory** → *System* → *Password Settings Container* → *Nuevo* → *Configuración de contraseña*, y se aplican a **usuarios o grupos globales**, no a OU. Por ejemplo: 16 caracteres para el grupo de administradores y 14 para el resto.

    ```powershell
    New-ADFineGrainedPasswordPolicy -Name "PSO-Admins" -Precedence 10 -MinPasswordLength 16 `
        -ComplexityEnabled $true -LockoutThreshold 5 -MaxPasswordAge "0.00:00:00"
    Add-ADFineGrainedPasswordPolicySubject -Identity "PSO-Admins" -Subjects "Admins. del dominio"
    ```

!!! note "Caducidad de contraseñas: recomendación actual"
    Obligar a cambiar la contraseña cada pocos meses ya **no se recomienda**: los usuarios acaban usando contraseñas previsibles (`Verano2025!`, `Verano2026!`...). Microsoft eliminó la caducidad de sus líneas base de seguridad en 2019 y la guía NIST SP 800-63B aconseja cambiarla **solo cuando haya indicios de que está comprometida**. Lo recomendable es: contraseñas **largas** (14 o más), comprobación contra contraseñas conocidas o filtradas y **autenticación multifactor** donde sea posible. Aun así, muchas organizaciones mantienen la caducidad por normativa interna.


#### 2. Directivas de bloqueo de cuentas

Protegen contra ataques de fuerza bruta bloqueando cuentas tras intentos fallidos.

**Ubicación:**
```
Configuración del equipo
└── Directivas
    └── Configuración de Windows
        └── Configuración de seguridad
            └── Directivas de cuenta
                └── Directiva de bloqueo de cuentas
```

**Configuraciones principales:**

| Directiva | Descripción | Valor recomendado |
|-----------|-------------|-------------------|
| **Duración del bloqueo de cuenta** | Minutos que permanece bloqueada | 30 minutos (o hasta que un administrador la desbloquee = 0) |
| **Umbral de bloqueo de cuenta** | Intentos fallidos antes del bloqueo | 5-10 intentos |
| **Restablecer el contador de bloqueo después de** | Minutos para resetear el contador de intentos | 30 minutos |

**Ejemplo práctico:**

1. Configurar umbral: **5 intentos fallidos**
2. Duración: **30 minutos**
3. Restablecer contador: **30 minutos**

Resultado: Tras 5 intentos fallidos, la cuenta se bloquea 30 minutos automáticamente.


#### 3. Directivas de auditoría

Registran eventos de seguridad en el Visor de eventos para detectar actividades sospechosas.

**Ubicación:**
```
Configuración del equipo
└── Directivas
    └── Configuración de Windows
        └── Configuración de seguridad
            └── Directivas locales
                └── Directiva de auditoría
```

**Categorías principales:**

| Evento | Qué audita | Cuándo habilitar |
|--------|------------|------------------|
| **Auditar eventos de inicio de sesión de cuenta** | Intentos de autenticación en el dominio | Siempre (Correcto y Error) |
| **Auditar la administración de cuentas** | Creación, modificación, eliminación de cuentas | Siempre (Correcto y Error) |
| **Auditar el acceso al servicio de directorio** | Cambios en Active Directory | Entornos de alta seguridad |
| **Auditar eventos de inicio de sesión** | Inicios de sesión locales en equipos | Siempre (Correcto y Error) |
| **Auditar el acceso a objetos** | Acceso a archivos y carpetas | Carpetas sensibles |
| **Auditar cambios de directivas** | Modificaciones en GPO | Siempre (Correcto) |

!!! tip "Directiva de auditoría avanzada"
    Desde Windows Server 2008 R2 existe también la **Configuración de directiva de auditoría avanzada** (`Configuración de seguridad → Configuración de directiva de auditoría avanzada`), con 50+ subcategorías mucho más precisas. Microsoft recomienda usar la avanzada y **no mezclar ambas** en el mismo equipo, porque la avanzada sustituye a la básica y el resultado puede ser confuso.

**Configuración recomendada básica:**

1. Eventos de inicio de sesión de cuenta: **Correcto y Error**
2. Administración de cuentas: **Correcto y Error**
3. Cambios de directivas: **Correcto**
4. Inicio de sesión: **Error** (para detectar intentos fallidos)

!!! info "Ver eventos auditados"
    Los eventos se registran en:

    * **Visor de eventos** → Registros de Windows → Seguridad
    * Buscar Event ID específicos (ej: 4624 = inicio de sesión correcto, 4625 = inicio de sesión fallido)


### Directivas de escritorio y entorno de usuario

Estas directivas permiten personalizar y restringir el entorno de trabajo de los usuarios.

#### 1. Configuración del escritorio

**Ubicación:**
```
Configuración de usuario
└── Directivas
    └── Plantillas administrativas
        └── Escritorio
```

**Configuraciones comunes:**

| Directiva | Qué hace | Ruta específica |
|-----------|----------|-----------------|
| **Ocultar y deshabilitar todos los elementos del escritorio** | Escritorio vacío sin iconos | Escritorio |
| **Quitar el icono Papelera de reciclaje del escritorio** | Oculta la papelera | Escritorio |
| **Tapiz del escritorio** (*Desktop Wallpaper*) | Establece una imagen corporativa | Escritorio\Escritorio |
| **Impedir cambiar el fondo de escritorio** | Bloquea el cambio de fondo | Panel de control\Personalización |

**Ejemplo: Establecer fondo corporativo**

1. Navegar a: `Configuración de usuario → Directivas → Plantillas administrativas → Escritorio → Escritorio`
2. Editar **"Tapiz del escritorio"** (*Desktop Wallpaper*)
3. **Habilitar** la directiva
4. Introducir ruta UNC: `\\servidor\compartido\fondocorporativo.jpg`
5. Seleccionar estilo: **Centrar, Mosaico, Expandir, Ajustar, Rellenar**
6. Aplicar


!!! tip "Compartir imágenes corporativas"
    Guarda las imágenes en una **carpeta compartida de un servidor de archivos** con permiso de **Lectura** para *Usuarios autentificados*, por ejemplo `\\servidor\Recursos$\Fondos\fondo.jpg`.

    No es buena idea usar `SYSVOL` como almacén de ficheros: se replica a **todos** los controladores de dominio y está pensado solo para directivas y scripts.

!!! note "Nombres de las directivas"
    Los nombres exactos pueden variar ligeramente entre versiones de Windows y de las plantillas ADMX. Si no encuentras una directiva, usa **clic derecho sobre *Plantillas administrativas* → *Opciones de filtro...*** y busca por palabra clave.


#### 2. Menú Inicio y barra de tareas

**Ubicación:**
```
Configuración de usuario
└── Directivas
    └── Plantillas administrativas
        └── Menú Inicio y barra de tareas
```

**Restricciones comunes:**

| Directiva | Efecto |
|-----------|--------|
| **Quitar el menú Ejecutar del menú Inicio** | El usuario no puede usar Win+R |
| **Impedir cambios en la configuración de la barra de tareas y del menú Inicio** | Bloquea personalización |
| **Quitar y evitar el acceso a los comandos Apagar, Reiniciar, Suspender e Hibernar** | Impide apagar el equipo (útil en terminales compartidos) |

!!! warning "Windows 11"
    Muchas directivas de *Menú Inicio y barra de tareas* se diseñaron para versiones anteriores y **no tienen efecto en Windows 11**. Revisa en la descripción de cada directiva el apartado *"Compatible con"* y compruébalo siempre en un cliente.

**Ejemplo: Bloquear Panel de control y Configuración**

1. Navegar a `Configuración de usuario → Directivas → Plantillas administrativas → Panel de control`
2. Buscar **"Prohibir el acceso a Configuración de PC y a Panel de control"**
3. **Habilitar** la directiva
4. Aplicar

El usuario no podrá acceder al Panel de control por ningún medio.

#### 3. Restricciones del Explorador de Windows

**Ubicación:**
```
Configuración de usuario
└── Directivas
    └── Plantillas administrativas
        └── Componentes de Windows
            └── Explorador de archivos
```

**Configuraciones útiles:**

| Directiva | Descripción |
|-----------|-------------|
| **Ocultar estas unidades especificadas en Mi PC** | Oculta unidades (A:, C:, D:, etc.) |
| **Impedir el acceso a las unidades desde Mi PC** | Bloquea acceso real a las unidades |
| **Quitar la ficha Seguridad** | Los usuarios no ven permisos de archivos |
| **No permitir que se abran las Opciones de carpeta desde el botón Opciones de la pestaña Vista de la cinta** | Impide cambiar configuración del explorador |

**Ejemplo: Ocultar unidad C:**

1. Buscar **"Ocultar estas unidades especificadas en Mi PC"**
2. **Habilitar**
3. Seleccionar: **"Restringir sólo la unidad C"**
4. Aplicar

!!! warning "Diferencia importante"
    * **Ocultar unidades**: No se ve en el explorador pero se puede acceder escribiendo la ruta
    * **Impedir acceso**: Bloquea acceso real incluso escribiendo la ruta


### Directivas de instalación y restricción de software

#### 1. Restricciones de software (AppLocker / Software Restriction Policies)

Controlan qué aplicaciones pueden ejecutarse en los equipos.

!!! danger "Requisito de edición"
    Las reglas de AppLocker configuradas **mediante GPO solo se aplican en Windows Enterprise, Education y Windows Server**. En **Windows 10/11 Pro** la GPO se recibe pero **no tiene efecto**. Si los clientes son Pro, para restringir aplicaciones habrá que usar las directivas de *Restricción de software* (SRP, más antiguas) o la directiva *"Ejecutar solo aplicaciones Windows especificadas"* de Plantillas administrativas. El sucesor de AppLocker es **App Control para empresas** (antes WDAC).

**Ubicación:**
```
Configuración del equipo
└── Directivas
    └── Configuración de Windows
        └── Configuración de seguridad
            └── Directivas de control de aplicaciones
                └── AppLocker
```

**Tipos de reglas:**

* **Reglas ejecutables**: .exe, .com
* **Reglas de Windows Installer**: .msi, .msp
* **Reglas de scripts**: .ps1, .bat, .cmd, .vbs
* **Reglas de aplicaciones empaquetadas**: Apps de Microsoft Store
* **Reglas de DLL**: Librerías (alto impacto en rendimiento)

!!! warning "Primero las reglas predeterminadas"
    En cuanto existe **una sola regla** de un tipo (por ejemplo, ejecutables), AppLocker **bloquea todo lo que no esté expresamente permitido** para ese tipo. Antes de crear una regla *Denegar* hay que hacer clic derecho en el tipo de regla → **"Crear reglas predeterminadas"** (permiten Windows y Archivos de programa). Si no, los usuarios no podrán ni abrir el explorador.

**Ejemplo: Bloquear ejecución desde carpeta Descargas**

1. En AppLocker, clic derecho en **"Reglas ejecutables"** → **"Crear reglas predeterminadas"**
2. Clic derecho en **"Reglas ejecutables"** → **"Crear nueva regla..."**
3. Siguiente → Seleccionar **"Denegar"**
4. Seleccionar usuarios/grupos afectados
5. Siguiente → Condición: **"Ruta de acceso"**
6. Ruta: `%OSDRIVE%\Users\*\Downloads\*`
7. Siguiente → Dar nombre → Crear
8. En las **propiedades de AppLocker** (clic derecho sobre *AppLocker*), pestaña *Aplicación*, marcar **"Configurado"** para *Reglas ejecutables* y elegir **"Solo auditar"** para probar o **"Aplicar reglas"** para bloquear

Los usuarios no podrán ejecutar archivos .exe desde su carpeta de Descargas. En modo **Solo auditar** no se bloquea nada, pero se registra en `Visor de eventos → Registros de aplicaciones y servicios → Microsoft → Windows → AppLocker`, lo que permite comprobar el efecto antes de aplicar.

!!! note "Variables de ruta en AppLocker"
    AppLocker no admite todas las variables de entorno; solo reconoce algunas propias como `%OSDRIVE%`, `%WINDIR%`, `%SYSTEM32%`, `%PROGRAMFILES%`, `%REMOVABLE%` y `%HOT%`. Por eso se usa `%OSDRIVE%\Users\*\Downloads\*` en lugar de `%USERPROFILE%`.

!!! info "Activar servicio AppLocker"
    Para que AppLocker funcione, el servicio **"Identidad de aplicación"** (*AppIDSvc*) debe estar iniciado y en **Automático**. Se configura mediante GPO en:

    ```
    Configuración del equipo → Directivas → Configuración de Windows → Configuración de seguridad → Servicios del sistema → Identidad de aplicación → Automático
    ```


#### 2. Instalación de software

Permite desplegar aplicaciones automáticamente a usuarios o equipos.

**Ubicación:**
```
Configuración del equipo (o usuario)
└── Directivas
    └── Configuración de software
        └── Instalación de software
```

**Métodos de implementación:**

| Método | Cuándo se instala | Descripción |
|--------|-------------------|-------------|
| **Asignado (equipo)** | Al arrancar el equipo | Instalación automática y obligatoria |
| **Asignado (usuario)** | Al iniciar sesión | Aparece en Programas, se instala al usar |
| **Publicado (solo usuario)** | Nunca automáticamente | Disponible en *Panel de control → Programas → Obtener programas* |

**Ejemplo: Desplegar 7-Zip en todos los equipos**

**Requisitos previos:**

1. Tener el archivo **.msi** de 7-Zip
2. Compartir en ubicación accesible: `\\servidor\software\7zip.msi`
3. Dar permisos de lectura a "Equipos del dominio"

**Pasos:**

1. Editar GPO vinculada a la OU con los equipos
2. Ir a: `Configuración del equipo → Instalación de software`
3. Clic derecho → **"Nuevo"** → **"Paquete..."**
4. Navegar usando ruta UNC (no letra de unidad) hasta el .msi
5. Seleccionar el archivo
6. Elegir **"Asignado"**
7. Aceptar

Al reiniciar, los equipos instalarán 7-Zip automáticamente. Puede hacer falta **reiniciar dos veces** (ver *¿Cuándo se aplican las directivas?* en la introducción) o activar la directiva *"Esperar siempre a la red al iniciar el equipo y al iniciar sesión"*.

!!! warning "Solo archivos .msi"
    La instalación de software mediante GPO solo admite archivos Windows Installer (.msi). Para ejecutables (.exe), usa scripts de inicio.


### Redirección de carpetas

Redirige carpetas del perfil de usuario a ubicaciones de red centralizadas.

**Ubicación:**
```
Configuración de usuario
└── Directivas
    └── Configuración de Windows
        └── Redirección de carpetas
```

**Carpetas que se pueden redirigir:**

* Documentos
* Escritorio
* Menú Inicio
* Música, Imágenes, Vídeos
* Descargas
* Favoritos

**Ventajas:**

* ✅ **Copias de seguridad centralizadas**: Los datos están en el servidor
* ✅ **Movilidad**: El usuario accede a sus archivos desde cualquier equipo
* ✅ **Libera espacio**: No se almacena localmente en el equipo

**Ejemplo: Redirigir carpeta Documentos**

**Preparación:**

1. Crear la carpeta en el servidor (por ejemplo, `D:\Redireccion`) y compartirla como `Redireccion$`
2. Permisos de **recurso compartido**:
    * Usuarios autentificados: **Control total** (el control real lo hace NTFS)
3. Permisos **NTFS** de la carpeta raíz (deshabilitar la herencia antes):

    | Quién | Permiso | Se aplica a |
    |-------|---------|-------------|
    | SYSTEM | Control total | Esta carpeta, subcarpetas y archivos |
    | Administradores | Control total | Esta carpeta, subcarpetas y archivos |
    | CREATOR OWNER | Control total | **Solo subcarpetas y archivos** |
    | Usuarios del dominio (o el grupo de usuarios que se redirige) | Mostrar carpeta / leer datos, Crear carpetas / anexar datos, Leer atributos, Recorrer carpeta | **Solo esta carpeta** |

!!! danger "No dar Modificar a todos en la raíz"
    Si en la carpeta raíz se da *Modificar* a *Usuarios del dominio* para *esta carpeta, subcarpetas y archivos*, **cualquier usuario podrá abrir y borrar las carpetas de los demás**. Con la tabla anterior cada usuario solo puede **crear** su carpeta y, como es su propietario (CREATOR OWNER), solo él tiene acceso a ella.

**Configuración:**

1. En GPO, navegar a Redirección de carpetas
2. Clic derecho en **"Documentos"** → **"Propiedades"**
3. Configuración: **"Básica: redirigir las carpetas de todos a la misma ubicación"**
4. Ubicación de carpeta de destino: **"Crear una carpeta para cada usuario en la ruta de acceso raíz"**
5. Ruta de acceso raíz: `\\servidor\Redireccion$` (solo la raíz; Windows añade automáticamente `\%USERNAME%\Documents`)
6. Pestaña **"Configuración"**:
    * ✅ Conceder al usuario derechos exclusivos
    * ✅ Mover el contenido a la nueva ubicación
7. Aceptar

!!! tip "Variable %USERNAME%"
    Si en lugar de la opción anterior se elige **"Redirigir a la siguiente ubicación"**, hay que escribir la ruta completa usando la variable `%USERNAME%`, que se sustituye por el nombre de cada usuario: `\\servidor\Redireccion$\%USERNAME%\Documentos`.

!!! note "Redirección y perfiles móviles"
    No uses la misma carpeta compartida para la redirección y para los perfiles móviles. Si se usan ambos, la redirección hace que el perfil móvil sea mucho más pequeño y el inicio de sesión más rápido.


### Scripts de inicio y cierre de sesión

Permiten ejecutar scripts automáticamente en momentos específicos.

**Ubicación (Scripts de inicio/cierre de equipo):**
```
Configuración del equipo
└── Directivas
    └── Configuración de Windows
        └── Scripts (Inicio o apagado)
```

**Ubicación (Scripts de inicio/cierre de sesión de usuario):**
```
Configuración de usuario
└── Directivas
    └── Configuración de Windows
        └── Scripts (Inicio o cierre de sesión)
```

**Tipos de scripts:**

* **.bat / .cmd**: Scripts de MS-DOS/Windows
* **.ps1**: Scripts de PowerShell
* **.vbs**: Visual Basic Script

**Ejemplo: Mapear unidad de red al iniciar sesión mediante script**

!!! tip "Hoy se suele hacer con Preferencias"
    Para mapear unidades de red e impresoras lo habitual hoy es usar **Preferencias** (ver el apartado *Preferencias: asignación de unidades de red* más abajo), que no necesitan scripts y permiten aplicar cada unidad solo a un grupo. El script sigue siendo útil para tareas que no cubren las Preferencias.

**Crear el script:**

1. Crear archivo `mapear_unidad.bat`:
```batch
@echo off
net use Z: \\servidor\compartido
```

**Configurar GPO:**

1. Editar GPO
2. Ir a: `Configuración de usuario → Directivas → Configuración de Windows → Scripts (Inicio o cierre de sesión) → Iniciar sesión`
3. Pulsar **"Mostrar archivos..."**: se abre la carpeta de scripts **de esa GPO** dentro de SYSVOL. Copiar ahí `mapear_unidad.bat`
4. Hacer clic en **"Agregar..."** → **"Examinar..."** y seleccionar `mapear_unidad.bat`
5. Aceptar

Así el script se replica junto con la GPO a todos los controladores de dominio.

Al iniciar sesión, se mapeará automáticamente la unidad Z:.

!!! info "Scripts PowerShell"
    Los scripts `.ps1` se añaden en la pestaña **"Scripts de PowerShell"** de la misma ventana, no en la pestaña *Scripts*. Si el equipo tiene una directiva de ejecución restrictiva, puede ser necesario configurarla con:

    ```
    Configuración del equipo → Directivas → Plantillas administrativas → Componentes de Windows
    → Windows PowerShell → Activar la ejecución de scripts
    ```

### Preferencias: asignación de unidades de red

Las **Preferencias** permiten mapear unidades, impresoras, accesos directos, etc. sin scripts.

**Ubicación:**
```
Configuración de usuario
└── Preferencias
    └── Configuración de Windows
        └── Asignaciones de unidades
```

**Ejemplo: Unidad `Z:` solo para el grupo `gVentas`**

1. Clic derecho en **"Asignaciones de unidades"** → **"Nuevo"** → **"Unidad asignada"**
2. Acción: **"Actualizar"** (crea la unidad si no existe y la corrige si ha cambiado)
3. Ubicación: `\\servidor\Ventas`
4. Volver a conectar: marcado · Etiqueta: `Ventas` · Letra de unidad: `Z`
5. Pestaña **"Común"** → marcar **"Destino de nivel de elemento"** → **"Destino..."**
6. **"Nuevo elemento"** → **"Grupo de seguridad"** → seleccionar `gVentas` → Aceptar

Con el **destino de nivel de elemento** una sola GPO puede contener las unidades de todos los departamentos, y cada usuario recibe solo las de sus grupos.

!!! info "Acciones de una preferencia"
    * **Crear**: solo la crea si no existe
    * **Reemplazar**: la borra y la vuelve a crear cada vez
    * **Actualizar**: la crea o modifica (la más habitual)
    * **Eliminar**: la quita


### Plantillas administrativas adicionales

#### Almacén central de plantillas (ADMX)

Las *Plantillas administrativas* se definen en ficheros **`.admx`** (y su traducción **`.adml`**). Por defecto el editor usa los de la carpeta `C:\Windows\PolicyDefinitions` **del equipo desde el que se edita**, por lo que distintos administradores pueden ver directivas distintas.

Lo recomendable es crear el **almacén central** en SYSVOL; si existe, todos los editores lo usan:

```
\\empresa.local\SYSVOL\empresa.local\Policies\PolicyDefinitions\        ← ficheros .admx
\\empresa.local\SYSVOL\empresa.local\Policies\PolicyDefinitions\es-ES\  ← ficheros .adml
```

Para crearlo basta con copiar ahí el contenido de `C:\Windows\PolicyDefinitions` (o las plantillas más recientes que publica Microsoft). Para añadir plantillas de otros productos (Microsoft Edge, Office, Google Chrome...) se descargan del fabricante y se copian en las mismas carpetas.

#### 1. Microsoft Edge

Internet Explorer está **retirado** desde 2022. Las plantillas de **Microsoft Edge no vienen incluidas** en Windows Server: hay que descargarlas (*Microsoft Edge for Business → plantillas de directivas*) y copiarlas al almacén central. A partir de ese momento aparece:

**Ubicación:**
```
Configuración de usuario (o equipo)
└── Directivas
    └── Plantillas administrativas
        └── Microsoft Edge
```

**Configuraciones útiles:**

* Establecer página principal predeterminada
* Deshabilitar modo InPrivate
* Configurar sitios de confianza
* Bloquear extensiones no autorizadas
* Configurar proxy


#### 2. Windows Update

**Ubicación:**
```
Configuración del equipo
└── Plantillas administrativas
    └── Componentes de Windows
        └── Windows Update
```

**Configuraciones importantes:**

* Configurar actualizaciones automáticas
* Especificar servidor WSUS interno (WSUS sigue disponible, pero Microsoft lo ha declarado **en desuso** y no recibirá nuevas funciones)
* Programar día y hora de instalación
* Aplazar actualizaciones de calidad y de características (*Windows Update para empresas*)

