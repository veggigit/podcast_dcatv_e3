## Banners: Apoyo de contenido (Lower Third)

### Estilos Base
- **Posición:** Parte inferior de la pantalla (`bottom: 6%`, margen lateral de `5%`).
- **Dimensiones:** `max-width: 650px` para bloques de "Dato" y `width: fit-content` (máx. `550px`) para "Anfitriona" e "Invitada".
- **Contenedor:**
  - `background: rgba(15, 15, 20, 0.78)`
  - `backdrop-filter: blur(8px)` *(da un acabado moderno tipo glassmorphism)*
  - `padding: 1rem 1.25rem`
  - `border-radius: 0.8rem`
  - `border-left: 4px solid #3b82f6` *(1px es casi imperceptible en video 1080p/4K)*
- **Tipografía:**
  - `color: #ffffff`
  - `font-size: 1.15rem` (line-height: 1.4)
  - La etiqueta previa al símbolo `|` (Anfitriona, Invitada, Dato) debe ir destacada en **negrita**, en mayúsculas y con color de acento (`#60a5fa`), eliminando el carácter `|` o reemplazándolo por un salto de línea o badge sutil.

### Reglas de Animación y Tiempos
- **Curva de animación:** Suave y moderna (`cubic-bezier(0.22, 1, 0.36, 1)`), duración de entrada/salida de `0.6s` combinando desplazamiento + opacidad (`opacity: 0` a `1`).
- **Variantes por tipo:**
  1. **Anfitriona:** Alineado a la **izquierda**. Entra deslizándose desde la izquierda (`translateX(-40px)`) y sale hacia la izquierda.
  2. **Invitada:** Alineado a la **derecha** (con `border-right` en lugar de `border-left` para mantener simetría, o manteniendo `border-left`). Entra deslizándose desde la derecha (`translateX(40px)`) y sale hacia la derecha.
  3. **Dato:** Alineado a la **izquierda**. Entra deslizándose desde abajo (`translateY(30px)`) y sale hacia abajo.

## Logos: Uso y buenas prácticas

### Reglas estrictas de implementación
- **Sin fondos añadidos:** Está estrictamente prohibido agregar formas, contenedores, placas, tarjetas o fondos sólidos/degradados detrás de los logos, tanto en piezas estáticas como en animaciones.
- **Transparencia obligatoria:** Renderizar siempre el archivo del logo respetando su canal alfa (fondo 100% transparente). No rellenar ni modificar el área transparente.
- **Fidelidad cromática:** Mantener exactamente los colores originales del archivo fuente. Prohibido aplicar filtros de color, tintes (`tint`), modos de fusión (`mix-blend-mode`) o inversiones de tono no autorizadas.
- **Sin efectos ni elevación:** Prohibido aplicar sombras paralelas (`box-shadow`, `drop-shadow`), resplandores (`glow`), bordes o relieves sobre el logo.
- **Integridad geométrica:** Mantener la relación de aspecto original (`aspect-ratio` bloqueado). No estirar, rotar, recortar ni deformar el isotipo o logotipo.
