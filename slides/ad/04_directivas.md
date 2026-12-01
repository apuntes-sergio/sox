---
slides:
  title: Directivas de grupo (GPO)
---

# Directivas de grupo
## GPO en Active Directory

Administración de sistemas Windows

---

## El problema

- 30 equipos, 120 usuarios
- Mismo fondo, mismas unidades de red, misma política de contraseñas…
- ¿Equipo por equipo? ❌

**Solución:** configurar **una vez** en el servidor y que se aplique sola ✅

Note:
Preguntar: ¿cómo configurarías el fondo de escritorio en 30 equipos? ¿Y si mañana cambia?
Introducir la idea de "configuración centralizada".

---

## ¿Qué es una GPO?

Un **conjunto de configuraciones** que se aplica a **usuarios** y **equipos** del dominio

- Se crea y edita en el servidor (**GPMC** → `gpmc.msc`)
- Se **vincula** a un sitio, al dominio o a una **OU**
- Los clientes la descargan y la aplican solos

---

## Dos mitades en cada GPO

| Configuración del **equipo** | Configuración de **usuario** |
|---|---|
| Afecta al ordenador | Afecta a la persona |
| Da igual quién inicie sesión | Le sigue a cualquier equipo |
| Se aplica al **arrancar** | Se aplica al **iniciar sesión** |

Y además: cada **90 ± 30 min** en segundo plano (DC: 5 min)

Note:
Ejemplo de cada una: desactivar USB (equipo) vs fondo de escritorio (usuario).

---

## Directivas vs Preferencias

|  | **Directivas** | **Preferencias** |
|---|---|---|
| ¿El usuario puede cambiarlo? | No (aparece en gris) | Sí, entre actualizaciones |
| Si la GPO deja de aplicarse | Se **revierte** | **Se queda** |
| Ejemplos | Contraseñas, restricciones | Unidades de red, impresoras, accesos directos |

> Debe cumplirse siempre → **Directiva** · Comodidad o configuración inicial → **Preferencia**

---

## ¿Dónde se guarda una GPO?

- **GPC** → en **Active Directory** (nombre, GUID, versión, permisos)
- **GPT** → en **SYSVOL** (`\\dominio\SYSVOL\dominio\Policies\{GUID}`)
- Se replican a todos los controladores de dominio

Note:
Enseñar la carpeta SYSVOL y relacionar el GUID con la pestaña Detalles de la GPO en GPMC.

---

## Orden de aplicación: LSDOU

<img src="imgs/directivas/jerarquia_directivas.png" style="max-height:520px">

Local → Sitio → Dominio → OU · **La última en aplicarse gana**

---

## Crear y vincular

<img src="imgs/directivas/crear_directiva_desde_OU.png" style="max-height:380px">

- **Crear un GPO en este dominio y vincularlo aquí** (sobre la OU)
- O crear en *Objetos de directiva de grupo* y después **Vincular un GPO existente**

> Sin vínculo, la GPO **no hace nada**

---

## Editar una directiva

<img src="imgs/directivas/editor_directiva_grupo.png" style="max-height:330px">

Cada directiva tiene 3 estados:

- **No configurada** → la GPO no toca nada
- **Habilitada** / **Deshabilitada** → se impone ese valor

---

## Demo

1. Crear la OU y mover un usuario y un equipo
2. Crear GPO vinculada a la OU → fondo de escritorio
3. En el cliente: `gpupdate /force`
4. Comprobar: `gpresult /r`

Note:
DEMO EN CLASE (5-10 min)
- Fondo: Configuración de usuario > Directivas > Plantillas administrativas > Escritorio > Escritorio > Tapiz del escritorio
- Imagen en un recurso compartido con Lectura para Usuarios autentificados (no en SYSVOL)
- Enseñar gpresult /r sin elevar (solo usuario) y elevado (equipo + usuario administrador)

---

## Ámbito: a quién se aplica

<img src="imgs/directivas/ambito_directiva.png" style="max-height:360px">

1. **Dónde está vinculada** (sitio, dominio, OU)
2. **Filtrado de seguridad** (usuarios, grupos, equipos)
3. **Filtro WMI** (sistema operativo, hardware…)

---

## Filtrado de seguridad

<img src="imgs/directivas/gpto_ventas.png" style="max-height:420px">

Quitar *Usuarios autentificados* y agregar el grupo…

⚠️ **…y dar Lectura a *Equipos del dominio*** (pestaña Delegación)

Note:
MS16-072 (2016): el equipo lee la GPO con su propia cuenta. Si no tiene Lectura,
la GPO aparece como "denegada (inaccesible)" en gpresult y no se aplica a nadie.
Es el error más frecuente en las prácticas.

---

## GPO de equipo: aplicarla

1. Mover los equipos a la **OU** vinculada (*Computers* no admite GPO)
2. Editar solo la parte de **Configuración del equipo**
3. **Filtrado de seguridad**: quitar *Usuarios autentificados* y agregar *Equipos del dominio*
4. **Detalles › Estado de GPO** → *Configuración de usuario deshabilitada*

> El paso 3 solo en GPO de **equipo**. En las de usuario se deja *Usuarios autentificados*

Note:
Equipos del dominio no incluye a los controladores de dominio.

---

## GPO de equipo: verificarla

<img src="imgs/directivas/gpresult_equipo.png" style="max-height:300px">

1. En el cliente: `gpupdate /force` (reiniciar si lo pide)
2. Consola **como administrador** → `gpresult /r /scope computer`
3. La GPO debe salir en la parte de **equipo**, como **aplicada**

> Sin elevar, `gpresult /r` solo muestra la parte de **usuario**

---

## Herencia

- Las OU hijas **heredan** las GPO de los niveles superiores
- Las configuraciones **se suman**
- Si chocan, gana la **más cercana** al objeto
- Dentro de la misma OU, gana el **orden de vínculo 1**

---

## Bloquear herencia vs Exigido

<img src="imgs/directivas/herencia_exigido_bloqueo.svg" style="width:85%">

**Exigido siempre gana** · Bloquear herencia **no** bloquea las GPO de su propia OU

Note:
Entre dos GPO exigidas gana la de nivel SUPERIOR (dominio sobre OU).
Bloquear herencia tampoco afecta a la directiva local.

---

## Directivas típicas (1)

| Qué | Dónde | ⚠️ Ojo |
|---|---|---|
| Contraseñas y bloqueo | Equipo › Configuración de seguridad › Directivas de cuenta | Solo funciona en GPO **del dominio** |
| Fondo, panel de control | Usuario › Plantillas administrativas | Revisar si es compatible con Windows 11 |
| Unidades de red | Usuario › **Preferencias** › Asignaciones de unidades | Destino por grupo |

Note:
Contraseñas en una OU = solo cuentas LOCALES de esos equipos.
Para políticas distintas por grupo: directivas de contraseña específicas (FGPP) en el Centro de administración de AD.

---

## Directivas típicas (2)

| Qué | Dónde | ⚠️ Ojo |
|---|---|---|
| Instalar software | Equipo › Configuración de software | Solo `.msi`, ruta UNC, puede requerir 2 reinicios |
| Redirección de carpetas | Usuario › Configuración de Windows | Permisos NTFS de la raíz |
| AppLocker | Equipo › Directivas de control de aplicaciones | No funciona en Windows **Pro** |

---

## Comprobar y diagnosticar

<img src="imgs/directivas/gpresult_usuario.png" style="max-height:330px">

- `gpupdate /force` → aplicar ya
- `gpresult /r` · `gpresult /h informe.html` → qué se ha aplicado
- GPMC → **Resultados** (real) · **Modelado** (simulación)

---

## Checklist: «mi GPO no se aplica»

1. ¿Está **vinculada** y el vínculo **habilitado**?
2. ¿El usuario/equipo está en **esa OU**? (directiva de usuario → OU del **usuario**)
3. ¿**Filtrado de seguridad** correcto? (GPO de equipo → *Equipos del dominio*)
4. ¿Hay **Bloquear herencia** o una GPO con más prioridad?
5. ¿Es de **primer plano**? (software, redirección → reiniciar o cerrar sesión)
6. `gpresult /r` → ¿aparece como **aplicada** o como **filtrada**?

---

## Resumen

- GPO = configuración centralizada para **equipos** y **usuarios**
- Sin **vínculo** no hace nada · orden **LSDOU** · gana la más cercana
- **Exigido** > Bloquear herencia
- Diagnóstico: `gpupdate` + `gpresult`

📖 Más detalle en los apuntes: *Directivas de grupo en Windows Server*
