# Game Design Document
# Football Idle Manager

**Versión:** 1.0  
**Fecha:** Junio 2026  
**Engine:** Godot 4 — GDScript  
**Plataforma objetivo:** Android (Google Play)  
**Estado:** Fase 1 completada ✅

---

## Índice

1. [Concepto y Feel](#1-concepto-y-feel)
2. [Core Loop](#2-core-loop)
3. [Mecánicas](#3-mecánicas)
4. [Economía](#4-economía)
5. [Progresión](#5-progresión)
6. [Alcance por fases](#6-alcance-por-fases)

---

## 1. Concepto y Feel

**Football Idle Manager** es un juego de gestión futbolística idle inspirado en Top Eleven: interfaz clara dividida por secciones, intuitiva, pensada para sesiones cortas recurrentes. El jugador lleva un club desde los bajos fondos hasta la élite nacional.

### Sesiones
- **Sesión típica:** 5-10 minutos, varias veces al día
- **Sesión larga:** 30+ minutos durante eventos especiales

### Filosofía de progresión
Crecimiento **uniforme y constante** mediante escalado relativo. El jugador siempre debe sentir que avanza, nunca que está atascado esperando.

> **Escalado relativo:** los costes suben proporcionalmente a los ingresos generados, manteniendo el tiempo real de adquisición constante a lo largo de toda la progresión.

### Monetización — Filosofía general
Sin Pay to Win. El dinero real **acelera o personaliza**, nunca bloquea contenido.

**Tres capas de monetización:**

| Capa | Descripción | Fase |
|---|---|---|
| 💰 Compra directa | Tokens con dinero real. Lotes de cosméticos (camisetas, escudos) | Fase 3 |
| 🎁 Gratis ganado | Tokens, Fichas y cosméticos por login diario y eventos | Fase 3 |
| 🎟️ Pase de temporada | Recompensas mensuales por nivel de pase | Fase 5 |

---

## 2. Core Loop

```
┌─────────────────────────────────────────────┐
│                                             │
│   ABRIR APP                                 │
│       ↓                                     │
│   Recoger ingresos idle acumulados          │
│       ↓                                     │
│   Gestionar club                            │
│   (fichajes, mejoras de estadio, staff)     │
│       ↓                                     │
│   Preparar partido                          │
│   (estilo de juego + sustituciones)         │
│       ↓                                     │
│   Simular partido → Recompensas             │
│       ↓                                     │
│   CERRAR APP                                │
│       ↓                                     │
│   El club sigue generando ingresos idle     │
│                                             │
└─────────────────────────────────────────────┘
```

### Partidos
- **Simulación automática** disponible para sesiones rápidas
- **Interacción opcional durante el partido:**
  - Elegir estilo de juego: Ataque / Equilibrado / Defensa
  - Realizar sustituciones desde el banco

### Entre partidos
Gestión del club: mercado de jugadores y mejoras del estadio. Sin actividades extra en Fase 2, extensible en fases posteriores.

---

## 3. Mecánicas

### 3.1 Jugadores y Plantilla

**Fichajes:**
- **Mercado rotatorio:** se actualiza automáticamente cada X horas con jugadores disponibles
- **Ojeador:** ofrece jugadores especiales periódicamente *(Fase 3)*

**Atributos de jugadores:**
- **Fase 2-3:** Valoración global única (overall) por jugador
- **Fase 4+:** Atributos individuales (velocidad, disparo, defensa...) y sistema de mejora por jugador

**Plantilla:**
- 11 titulares + 5 suplentes = **16 jugadores**
- Las sustituciones durante el partido se realizan desde el banco

---

### 3.2 Estadio e Infraestructura

El estadio es el corazón del sistema idle: genera dinero mientras el jugador no está en la app.

**Mejoras disponibles:**

| Mejora | Función | Fase |
|---|---|---|
| 🏟️ Gradas | Más aforo → más ingresos por partido | **Fase 2** |
| 🛍️ Tienda del club | Ingresos idle pasivos (sin partido) | **Fase 2** |
| 💪 Gimnasio | Boost al overall de jugadores | Fase 3 |
| 🏥 Enfermería | Reduce tiempo de lesiones | Fase 3 |
| 🎯 Centro de entrenamiento | Gana experiencia entre partidos | Fase 4+ |
| 🤵 Palco VIP | Ingresos premium vinculados a monetización | Fase 4+ |

**Tiempos de construcción:** cada mejora tiene un timer real. Se puede acelerar con Tokens premium.

**Representación visual:**
- Fase 2 → UI funcional (números, botones, iconos)
- Fase 4 → Imagen estática del estadio que evoluciona en 4 hitos visuales (barrio → regional → nacional → élite)

---

### 3.3 Divisiones y Progresión Competitiva

**5 divisiones iniciales**, extensibles con actualizaciones:

| División | Nombre |
|---|---|
| 5ª | Liga de Barrio |
| 4ª | Regional Preferente |
| 3ª | Tercera División |
| 2ª | Segunda División |
| 1ª | Primera División |

**Ascenso y descenso:**
- **Sube:** el campeón de liga asciende a la división superior
- **Baja:** el último clasificado desciende a la división inferior

**Rivales:** 100% equipos generados por IA. Rankings globales de jugadores reales en versiones futuras si hay base de usuarios suficiente.

**Competiciones:**
- **Liga:** Fase 2
- **Copa:** Fase 4 (reutiliza la lógica de partidos ya construida)

---

## 4. Economía

### Dos monedas

| Moneda | Nombre | Tipo | Rol |
|---|---|---|---|
| 💵 | **Fichas** | Básica | Abundante, motor del juego diario |
| 💎 | **Tokens** | Premium | Escasa, decisiones importantes |

### Cómo se consiguen

```
💵 FICHAS                       💎 TOKENS
──────────────────────          ──────────────────────
Ingresos idle                   Login diario (pocos)
Resultado de partidos           Eventos especiales
Login diario                    Logros y hitos
Eventos y logros                Pase de temporada (Fase 5)
                                Compra con dinero real
```

> **Clave del diseño:** los Tokens se pueden ganar gratis, pero despacio. El jugador que no paga puede conseguirlos; solo tarda más. Esto elimina el Pay to Win sin eliminar el incentivo de compra.

### Mercado de jugadores

| Tipo de jugador | Moneda |
|---|---|
| Jugadores normales | Fichas |
| Jugadores destacados | Fichas (muchas) o Tokens (pocos) |
| Ofertas del ojeador | Tokens exclusivamente |

### Exclusivo de Tokens

- ⚡ Acelerar timers de construcción del estadio
- 🎯 Acceso a ofertas del ojeador
- 🔄 Refrescar el mercado manualmente
- 🎨 Cosméticos: equipaciones, escudo, nombre del estadio
- 📦 Lotes especiales de jugadores

### Principio de escalado relativo

```
❌ Curva rota:  Coste ×10 cada nivel, ingresos ×2  → se vuelve imposible
✅ Curva sana:  Coste ×10 cada nivel, ingresos ×8  → siempre fluye igual
```

Los costes en Fichas suben proporcionalmente a los ingresos generados, manteniendo el tiempo real de adquisición constante a lo largo de toda la progresión.

---

## 5. Progresión

### Onboarding — Tutorial inicial (4 pasos)

Al iniciar el juego por primera vez, el jugador pasa por un tutorial guiado:

```
Paso 1 → Bienvenida: elige el nombre del club y su escudo
Paso 2 → Fichajes: contrata tu primer jugador desde el mercado
Paso 3 → Estadio: realiza tu primera mejora de gradas
Paso 4 → Partido: juega (simula) tu primer partido
```

Al completar el tutorial, el jugador recibe un **pack de bienvenida** con Fichas y Tokens.

### Misiones diarias

3 misiones simples que rotan cada 24h con recompensas de Fichas y Tokens ocasionales:

- *"Juega 2 partidos hoy"*
- *"Recoge ingresos de la tienda"*
- *"Ficha un jugador del mercado"*

### Logros permanentes

Hitos que se consiguen una sola vez y otorgan recompensas mayores:

| Logro | Recompensa |
|---|---|
| Gana tu primer partido | 💎 5 Tokens |
| Sube de división por primera vez | 📦 Lote de jugadores |
| Mejora el estadio 5 veces | 💵 500 Fichas |
| Ficha 10 jugadores | 💎 10 Tokens |
| Llega a Segunda División | 🎨 Equipación exclusiva |
| Llega a Primera División | 🎨 Escudo dorado exclusivo |

### Arco de progresión largo

```
Liga de Barrio
    ↓  ascenso
Regional Preferente
    ↓  ascenso
Tercera División
    ↓  ascenso
Segunda División
    ↓  ascenso
Primera División  ←  objetivo final
```

Cada división superior añade: rivales más duros, más ingresos idle, y nuevas mejoras desbloqueables en el estadio.

---

## 6. Alcance por Fases

### ✅ Fase 2 — Prototipo jugable

```
✅ Una división jugable (Liga de Barrio, 8 equipos IA)
✅ Plantilla base de 16 jugadores con overall único
✅ Mercado rotatorio de jugadores (solo Fichas)
✅ Mejora de Gradas y Tienda del estadio con timers
✅ Simulación de partidos + elección de estilo de juego
✅ Sustituciones básicas durante el partido
✅ Sistema de Fichas funcional
✅ Ingresos idle básicos (se acumulan con la app cerrada)
```

### ❌ Fuera de Fase 2

```
❌ Tokens y monetización real
❌ Tutorial guiado
❌ Logros y misiones diarias
❌ Ojeador
❌ Divisiones superiores a Liga de Barrio
❌ Representación visual del estadio
❌ Copa y competiciones extra
❌ Atributos individuales de jugadores
```

### 📅 Roadmap de fases

| Fase | Contenido principal |
|---|---|
| **Fase 0** | Entorno y fundamentos de Godot |
| **Fase 1** | Game Design Document ✅ |
| **Fase 2** | Prototipo jugable (ver arriba) |
| **Fase 3** | MVP completo: Tokens, monetización, ojeador, divisiones, tutorial, logros |
| **Fase 4** | Polish: atributos de jugadores, Copa, visual del estadio, cosméticos |
| **Fase 5** | Publicación: Google Play, pase de temporada, backend |

---

*Documento generado en Fase 1. Actualizar con cada nueva fase del proyecto.*
