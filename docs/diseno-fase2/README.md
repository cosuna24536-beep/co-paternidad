# Diseño Fase 2 — Ilustraciones e iconos SVG a medida + Phosphor completo

Fecha: 2026-12-02 · Rama: `main` · Dispositivo: Samsung Galaxy A55 (USB `RZCXB1WK7MR`, sesión `reviewer@coparentingmx.test`).

## 1. Ilustraciones SVG a medida (9)

Arte vectorial plano dibujado para CoParenting MX en azul `#1D4ED8` + acentos cálidos (`#059669`, `#F59E0B`, `#FF6B4A`), con atenuación automática en modo oscuro mediante `DarkIllustrationMapper` (`lib/theme/illustration_colors.dart`) y excluidas del árbol de accesibilidad (`AppIllustration` / `ExcludeSemantics`):

1. **Entrega de niños** (`assets/illustrations/custom/entrega_ninos.svg`): Calendario > `Protocolo de Pertenencias e Intercambio` y `Lista > Cambios` (`lib/screens/calendar_screen.dart`).
2. **Dos casas, un calendario** (`assets/illustrations/custom/dos_casas_calendario.svg`): Calendario > tarjeta superior de `Mes` y asistente `CustodySetupScreen` (`lib/screens/calendar_screen.dart`, `lib/screens/custody_setup_screen.dart`).
3. **Gastos 50/50** (`assets/illustrations/custom/gastos_50_50.svg`): Gastos > `Resumen`, cabecera de `Estado de cuenta` (`lib/screens/expenses_screen.dart`).
4. **Liquidación** (`assets/illustrations/custom/liquidacion.svg`): Gastos > `Liquidaciones`, cabecera `Cuentas claras y en calma` (`lib/screens/expenses_screen.dart`).
5. **Chat sin conflicto** (`assets/illustrations/custom/chat_sin_conflicto.svg`): Mensajes > cabecera `Hablemos con calma` (`lib/screens/messages_screen.dart`).
6. **Expediente médico pediátrico** (`assets/illustrations/custom/expediente_medico.svg`): Salud > tarjeta `Información Vital` (`lib/screens/medical_record_screen.dart`).
7. **Bitácora de crecimiento** (`assets/illustrations/custom/bitacora_crecimiento.svg`): Diario > tarjeta `DIARIO FAMILIAR` (`lib/screens/diary_screen.dart`).
8. **Paywall** (`assets/illustrations/custom/paywall_planes.svg`): Paywall > héroe `Escribe sin pelear` (`lib/screens/paywall_screen.dart`).
9. **Avatares de familia (set modular de 4)** (`assets/illustrations/avatars/{adulto_a,adulto_b,nino,nina}.svg` + `lib/widgets/family_avatar.dart`): Inicio (perfil superior, tarjetas de hijos y hoja Hero), Mi Perfil, Diario, Tarjeta de salud y Ajustes de Familia.

## 2. Iconos propios SVG (7)

Trazos `24x24` (`strokeWidth: 1.75`) consistentes con Phosphor Regular (`lib/widgets/app_custom_icon.dart`):

- `custodia.svg`: Inicio (métrica `Días contigo este mes`), `CustodyBanner`, cabecera `Dos hogares, un calendario` y `CustodySetupScreen`.
- `intercambio.svg`: Inicio (`HomePriorityCard`), `CustodySwapCard` y Calendario (`Mochila e intercambio`, `Solicitar cambio de día`, protocolo).
- `liquidacion.svg`: Gastos (`Liquidaciones` y botón `Saldar ... vía SPEI / CoDi`).
- `comprobante.svg`: Gastos (acción rápida `Subir comprobante`, indicador en tarjetas/detalle, `expense_receipt_actions.dart` y `expense_form_screen.dart`).
- `hito_medico.svg`: Salud (`Información Vital` y `ChildHealthCard`).
- `hito_crecimiento.svg`: Diario (`DIARIO FAMILIAR` y chip `Hito`) y Salud (`GrowthTimeline`).
- `tono_mensaje.svg`: Chat Familiar (`BiffComposer` en etiqueta `Revisar tono` y botón del compositor con tooltip `'Revisar mensaje'`, además de cabecera en `BiffReviewSheet`).

## 3. Migración restante a Phosphor

- Migrados los iconos Material restantes en los archivos de `apps/mobile-flutter/lib/` (incluyendo `p2p_chat_screen.dart`, `biff_composer.dart`, `biff_review_sheet.dart`, `NavigationRail` de `main_screen.dart`, Salud, Diario, Escuela, Tareas, Actividad, Custodia secundaria, Ajustes, Perfil, Documentos, Bóveda, Seguridad, Auth, Onboarding y Paywall).
- Verificación estática en `apps/mobile-flutter/lib/`: **0** ocurrencias de `\bIcons\.[a-zA-Z0-9_]+`.

## 4. Verificación técnica y en dispositivo

| Comprobación | Resultado |
| :--- | :--- |
| `flutter analyze` (`apps/mobile-flutter`) | 0 issues |
| `flutter test` (`apps/mobile-flutter`) | 183/183 tests passing (incluye 5 nuevos en `test/design_phase2_test.dart`) |
| Búsqueda `Icons.*` en `lib/` | 0 ocurrencias restantes |
| Galaxy A55 USB (`RZCXB1WK7MR`) tema claro (`0.8`) | Verificado en Inicio, Calendario, Gastos, Mensajes, Chat Familiar, Salud, Diario, Ajustes, Perfil y Paywall |
| Galaxy A55 tema oscuro | Verificado en Inicio, Calendario, Gastos, Liquidaciones, Mensajes, Chat Familiar, Salud, Diario y Paywall (`DarkIllustrationMapper` atenúa fondos claros sin deslumbrar) |
| Galaxy A55 texto grande (`font_scale 1.3`) | Verificado en Inicio, Calendario, Gastos, Liquidaciones, Mensajes y Diario; `logcat` con `0` `RenderFlex overflowed` y `0` excepciones de widgets |
| Accesibilidad (`uiautomator dump`) | Ilustraciones decorativas fuera del árbol; etiquetas semánticas confirmadas en Chat Familiar (`Atrás`, `Exportar historial legal a PDF`, `Activar revisión de tono`, `Revisar mensaje`, `Enviar`), Calendario y Ajustes |

## 5. Índice de capturas (`docs/diseno-fase2/`)

- **Tema claro (`font_scale 0.8`)**: `01_inicio_claro.png`, `02_inicio_hijos_claro.png`, `02b_inicio_mateo_hero_claro.png`, `03_perfil_claro.png`, `04_calendario_mes_claro.png`, `05_calendario_entrega_claro.png`, `06_calendario_cambios_claro.png`, `07_gastos_resumen_claro.png`, `08_gastos_lista_claro.png`, `09_gastos_liquidaciones_claro.png`, `10_mensajes_claro.png`, `11_chat_familiar_claro.png`, `12_salud_expediente_claro.png`, `13_diario_bitacora_claro.png`, `14_ajustes_familia_claro.png`, `15b_paywall_claro.png`.
- **Tema oscuro**: `16_inicio_oscuro.png`, `17_calendario_mes_oscuro.png`, `18_gastos_resumen_oscuro.png`, `19_gastos_liquidaciones_oscuro.png`, `20_mensajes_oscuro.png`, `21_chat_familiar_oscuro.png`, `22_salud_oscuro.png`, `23_diario_oscuro.png`, `23b_paywall_oscuro.png`.
- **Texto grande (`font_scale 1.3`)**: `24_inicio_1_3.png`, `25_calendario_1_3.png`, `26_gastos_resumen_1_3.png`, `26b_gastos_liquidaciones_1_3.png`, `27_mensajes_1_3.png`, `29_diario_1_3.png`.
- **Estado final A55**: `30_estado_final_a55.png` (Inicio al frente, tema claro, `font_scale 0.8`, TalkBack apagado, sesión `reviewer@coparentingmx.test` intacta).
