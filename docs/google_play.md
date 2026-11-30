# Publicar Pocket Pip en Google Play

Igual que Color Flow: cada cambio que llega a `main` lo compila `.github/workflows/play.yml` como paquete de Play
(`PocketPip.aab`, id **`nioro.pocket.pip`**, API 36) y, si están las llaves, **lo sube solo a Play Console**.
El paquete también queda en el release **`play`** de GitHub (en ramas, en `play-rama`).

La APK de GitHub (`com.nioro.pocketpip`) sigue igual y puede convivir con la de Play en el mismo teléfono
(son apps distintas; la partida no se comparte).

## 1. Secrets en GitHub (una sola vez)
GitHub → este repositorio → Settings → Secrets and variables → Actions → **New repository secret**:

| Nombre | Qué es |
|---|---|
| `UPLOAD_KEYSTORE_B64` | la llave de subida (`upload.jks`, en base64). **Puedes usar la misma de Color Flow.** |
| `UPLOAD_KEYSTORE_PASSWORD` | su contraseña |
| `UPLOAD_KEYSTORE_ALIAS` | el alias de la llave (si no lo pones se usa `upload`) |
| `PLAY_SERVICE_ACCOUNT_JSON` | la llave JSON de la cuenta de servicio. **Puede ser la misma de Color Flow.** |

Sin la llave de subida el paquete igual se compila, pero con una llave temporal (sirve solo para revisar).

Variable opcional `PLAY_TRACK` (pestaña Variables): `internal` (por defecto), `alpha` (prueba cerrada),
`beta` (prueba abierta) o `production`.

## 2. En Play Console (una sola vez)
1. **Crear la app**: Inicio → Crear app → nombre **Pocket Pip**, idioma Español (Latinoamérica), **Juego**,
   **Gratis**. Aceptar las declaraciones.
2. **Primera subida a mano** (Google no deja crear la app por la API): Pruebas → Prueba interna → Crear versión →
   subir `PocketPip.aab` del release **`play`** de GitHub. Aceptar la **firma de apps de Play** (Google guarda la
   llave final; la nuestra es solo de subida).
3. **Cuenta de servicio**: Play Console → Usuarios y permisos → Invitar usuario → el correo de la cuenta de
   servicio (la de Color Flow sirve) → permisos de **Versiones** sobre Pocket Pip.
4. **Productos integrados** (Monetizar → Productos → Productos integrados), con estos id exactos:

   | Id del producto | Tipo | Qué entrega | Precio sugerido |
   |---|---|---|---|
   | `bellotas_500` | consumible | 500 bellotas | $990 |
   | `bellotas_1200` | consumible | 1.200 bellotas | $1.990 |
   | `bellotas_3500` | consumible | 3.500 bellotas | $4.990 |
   | `bellotas_8000` | consumible | 8.000 bellotas | $9.990 |
   | `bellotas_20000` | consumible | 20.000 bellotas | $19.990 |
   | `pack_inicio` | una sola vez | 2.500 bellotas + 3 capibaras | $990 |
   | `capibara_permanente` | una sola vez | capibara para siempre | $1.499 |

   El juego muestra el precio que entrega Google (en la moneda de cada país).
5. **Contenido de la app** (Política → Contenido de la app):
   - Política de privacidad: `https://github.com/aedojoseeduardo9-bit/Mi-Pocket-Pit/blob/main/docs/privacidad.md`
   - Anuncios: **No**. Acceso a la app: todo disponible sin iniciar sesión.
   - Clasificación de contenido: responder el cuestionario (sin violencia, sin chat, con compras dentro de la app).
   - Público objetivo: si incluyes menores de 13 años, Google aplica la política de **Familias** (Pocket Pip ya la
     cumple: sin anuncios, sin datos personales).
   - Seguridad de los datos: **no se recopilan ni comparten datos** (las compras las procesa Google Play).
6. **Ficha de la tienda**: textos en `docs/play/ficha.md`; ícono `docs/play/icono_512.png`; gráfico destacado
   `docs/play/grafico_1024x500.png`; capturas `docs/play/captura_*.png`.

## 3. Probar y publicar
- **Probar compras sin pagar**: Configuración → Pruebas de licencias → agregar tu correo. Con esa cuenta, las
  compras de la prueba interna no cobran.
- **Cuentas personales nuevas**: Google exige una **prueba cerrada con al menos 12 personas durante 14 días** antes
  de pedir producción. Mientras tanto usa `PLAY_TRACK=alpha`.
- Después: Producción → Crear versión (o `PLAY_TRACK=production`).

Mientras la app no esté publicada, Play solo acepta versiones en **borrador**: el flujo lo intenta normal y, si
falla, la sube como borrador (hay que pulsar "Revisar y publicar" en Play Console).
