# Disaster SOS App – UI/UX Redesign Specification

**Screens:** Login, Sign Up, User Home (Dashboard)  
**Design System:** Modern, minimal, conversion-optimized  
**Date:** February 2025

---

## 1. Design System Foundation

### 1.1 Spacing (8pt Grid)

| Token | Value | Usage |
|-------|-------|-------|
| `xs` | 4px | Tight inline spacing |
| `s` | 8px | Between related elements |
| `m` | 12px | Form field spacing |
| `l` | 16px | Section padding, card internal |
| `xl` | 24px | Section gaps |
| `xxl` | 32px | Major section breaks |
| `xxxl` | 40px | Screen edge padding (horizontal) |
| `section` | 48px | Between major sections |

### 1.2 Border Radius

| Component | Radius | Notes |
|-----------|--------|-------|
| Buttons | 14px | Soft, modern |
| Input fields | 12px | Matches buttons |
| Cards | 16px | Primary surfaces |
| Modals/Bottomsheet | 20px (top corners) | Clear separation |
| Chips/Badges | 8px | Subtle rounding |
| Avatar/Icon containers | 12px or 50% | Consistent |

### 1.3 Shadows (Soft, Layered)

```
Card (elevation 1): 0 2px 8px rgba(0,0,0,0.06)
Card hover/pressed:  0 4px 16px rgba(0,0,0,0.08)
FAB/CTA:             0 6px 20px rgba(0,0,0,0.12)
Modal:               0 12px 40px rgba(0,0,0,0.15)
```

---

## 2. Color Palette

### Primary (Emergency/Trust)

| Name | Hex | Usage |
|------|-----|-------|
| Primary | `#E63946` | CTAs, links, focus rings |
| Primary Dark | `#C1121F` | Hover, pressed states |
| Primary Light | `#FEE2E2` | Backgrounds, success hints |

### Neutrals

| Name | Hex | Usage |
|------|-----|-------|
| Background | `#F8FAFC` | Screen background |
| Surface | `#FFFFFF` | Cards, inputs |
| Border | `#E2E8F0` | Dividers, borders |
| Text Primary | `#1E293B` | Headlines, body |
| Text Secondary | `#64748B` | Supporting text |
| Text Tertiary | `#94A3B8` | Placeholders, captions |

### Semantic

| Name | Hex | Usage |
|------|-----|-------|
| Success | `#059669` | Success states, safe zone |
| Warning | `#D97706` | Alerts, ETA |
| Error | `#DC2626` | Validation, errors |
| Info | `#0284C7` | Links, info |

### WCAG Contrast Notes

- Primary (#E63946) on White: ~4.5:1 (AA for large text)
- Text Primary (#1E293B) on Background: >7:1 (AAA)
- For small text on primary: use white (#FFFFFF)

---

## 3. Typography

### Font Stack (Flutter)

```dart
// Primary: System or Google Fonts
fontFamily: 'Inter'  // or 'SF Pro' (iOS) / 'Roboto' (Android)
```

### Scale

| Role | Size | Weight | Line Height | Letter Spacing |
|------|------|--------|-------------|----------------|
| H1 | 28px | 700 | 1.2 | -0.5 |
| H2 | 22px | 600 | 1.3 | 0 |
| H3 | 18px | 600 | 1.4 | 0.15 |
| Body Large | 16px | 400 | 1.5 | 0.25 |
| Body | 14px | 400 | 1.5 | 0.25 |
| Caption | 12px | 500 | 1.4 | 0.4 |
| Overline | 11px | 600 | 1.3 | 0.8 |

---

## 4. Login Screen – Wireframe & Layout

```
┌─────────────────────────────────────────┐
│  [safe area top]                        │
│                                         │
│     [Logo 72×72]  gradient circle       │  48px from top
│                                         │
│     Welcome Back                        │  H1, 28px
│     Sign in to access help              │  Caption, 14px
│                                         │
│  ┌─────────────────────────────────┐   │
│  │ User  |  Response Team          │   │  Segmented control, 48px
│  └─────────────────────────────────┘   │
│                                         │
│  Email                                  │
│  ┌─────────────────────────────────┐   │
│  │ ✉  Enter your email             │   │  Input 56px height
│  └─────────────────────────────────┘   │
│                                         │
│  Password                     Forgot?   │  "Forgot?" right-aligned
│  ┌─────────────────────────────────┐   │
│  │ 🔒 ••••••••              👁     │   │
│  └─────────────────────────────────┘   │
│                                         │
│  [ ] Remember me                        │  8px spacing
│                                         │
│  ┌─────────────────────────────────┐   │
│  │         Log In                   │   │  Primary CTA, 56px
│  └─────────────────────────────────┘   │
│                                         │
│  ─────── or continue with ───────       │  Divider with text
│                                         │
│  ┌────┐  ┌────┐  ┌────┐                │  Social buttons 48×48
│  │ G  │  │  )  │  │ f  │                │
│  └────┘  └────┘  └────┘                │
│                                         │
│  Don't have an account? Sign Up         │  Centered link
│                                         │
└─────────────────────────────────────────┘

Horizontal padding: 24px (mobile) / 32px (tablet)
```

### Login – Component Breakdown

| Component | Specs |
|-----------|-------|
| Logo | 72×72, gradient, shadow, 16px radius |
| Headline | H1, center, 16px below logo |
| Subtitle | Caption, center, 8px below headline |
| Segmented toggle | Full width, 48px height, 12px radius |
| Input fields | 56px height, 12px radius, 16px horizontal padding |
| Primary button | Full width, 56px height, 14px radius |
| Social buttons | 48×48, outlined, 12px radius |
| Forgot password | 12px, link style, right of "Password" label |

### Login – UX Improvements

1. **Forgot password** – Add "Forgot password?" next to Password label; route to `/forgot-password`.
2. **Remember me** – Persist session (Supabase session storage).
3. **Social login** – Add Google, Apple (optional), Facebook; start with Google only if simpler.
4. **Error states** – Inline error under field + SnackBar; red border on field.
5. **Loading state** – Button shows spinner, disabled; optional overlay.
6. **Disabled state** – Grey background, no shadow, 50% opacity.
7. **Focus state** – 2px primary border, smooth transition (200ms).

---

## 5. Sign Up Screen – Wireframe & Layout

```
┌─────────────────────────────────────────┐
│  [←]  Create Account                    │  Back + title
│                                         │
│     Join to get help during emergencies │  Caption
│                                         │
│  User  |  Response Team                 │  Segmented
│                                         │
│  Full Name                              │
│  ┌─────────────────────────────────┐   │
│  │ 👤  Enter your full name        │   │
│  └─────────────────────────────────┘   │
│                                         │
│  Email                                  │
│  ┌─────────────────────────────────┐   │
│  │ ✉  Enter your email             │   │
│  └─────────────────────────────────┘   │
│                                         │
│  Password                               │
│  ┌─────────────────────────────────┐   │
│  │ 🔒 ••••••••              👁     │   │
│  └─────────────────────────────────┘   │
│  [■■■□□] Weak                          │  Strength indicator
│                                         │
│  Confirm Password                       │
│  ┌─────────────────────────────────┐   │
│  │ 🔒 ••••••••              👁     │   │
│  └─────────────────────────────────┘   │
│                                         │
│  [ ] I agree to Terms & Conditions      │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │         Create Account          │   │  Primary CTA
│  └─────────────────────────────────┘   │
│                                         │
│  Already have an account? Log in        │
│                                         │
└─────────────────────────────────────────┘
```

### Sign Up – Component Breakdown

| Component | Specs |
|-----------|-------|
| Back button | 44×44 tap target, left-aligned |
| Headline | H1, 24px from top |
| Subtitle | Caption, 8px below |
| User type | Same segmented control as Login |
| Password strength | 4 segments, colors: red→orange→yellow→green |
| Terms checkbox | 24×24, 12px spacing from label |
| Error state | Red border, error text 12px below field |

### Sign Up – Error State Examples

| Scenario | Message | Placement |
|----------|---------|-----------|
| Empty email | "Please enter your email" | Below field |
| Invalid email | "Enter a valid email address" | Below field |
| Weak password | "Use 8+ chars, 1 number, 1 letter" | Below field |
| Passwords mismatch | "Passwords don't match" | Below confirm field |
| Terms unchecked | "Please accept Terms & Conditions" | Below checkbox |
| Email exists | "This email is already registered" | SnackBar + inline |

### Sign Up – Password Strength Indicator

```
Weak:     [■■■□□] red
Fair:     [■■■■□] orange
Good:     [■■■■■] yellow
Strong:   [■■■■■] green
```

- Rules: length ≥8, has number, has letter, has special char
- Show only when user starts typing

---

## 6. User Home Screen (Dashboard) – Wireframe & Layout

```
┌─────────────────────────────────────────┐
│  Disaster SOS          [🔔] [≡]         │  App bar, minimal
├─────────────────────────────────────────┤
│                                         │
│  Hi Ahmad 👋                            │  H1, personalized
│  Get help during emergencies            │  Caption
│                                         │
│  ┌─────────────────────────────────┐   │  Search (optional)
│  │ 🔍 Search or quick action       │   │  48px height
│  └─────────────────────────────────┘   │
│                                         │
│  ┌─ Active Emergency (if any) ──────┐   │
│  │ 🟥 Waiting for response    [View]│   │  Status card
│  └─────────────────────────────────┘   │
│                                         │
│  Quick Actions                          │  Section header
│  ┌──────┐ ┌──────┐ ┌──────┐            │
│  │ 🏥   │ │ 📍   │ │ 📜   │            │  3 cards, equal
│  │Support│ │ Safe │ │History│           │
│  └──────┘ └──────┘ └──────┘            │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │ Emergency Contacts              │   │  Secondary actions
│  └─────────────────────────────────┘   │
│  ┌─────────────────────────────────┐   │
│  │ Call Log                        │   │
│  └─────────────────────────────────┘   │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │    🚨 Start Emergency Chat      │   │  Primary CTA
│  └─────────────────────────────────┘   │
│                                         │
├─────────────────────────────────────────┤
│  [🏠]    [📋]    [⚙️]                  │  Bottom nav (optional)
└─────────────────────────────────────────┘
```

### Home – Component Breakdown

| Component | Specs |
|-----------|-------|
| App bar | 56px, surface color, subtle bottom border |
| Greeting | H1, 24px from top, emoji inline |
| Search bar | 48px height, 12px radius, placeholder only if needed |
| Status card | 16px radius, 16px padding, colored left border (4px) |
| Quick action cards | 3 columns, 16px gap, 16px radius, soft shadow |
| Secondary list items | 56px height, 16px horizontal padding |
| Primary CTA | Full width, 56px, fixed at bottom or end of scroll |
| Bottom nav | 56px, 3–4 items, icons + labels |

### Home – Empty States

| Scenario | Design |
|----------|--------|
| No emergency history | Illustration + "No emergencies yet" + "Report when needed" |
| No emergency contacts | "Add your first contact" + CTA |
| Loading | Skeleton cards (shimmer) for quick actions |

### Home – Loading Skeletons

```
┌─────────────────────────────────┐
│ ░░░░░░░░░░░  ░░░░░░            │  Shimmer animation
│ ░░░░░░░░░░░░░░░░░░░            │
└─────────────────────────────────┘
```

- Use `shimmer` package or custom `LinearProgressIndicator` with gradient
- Match card dimensions

---

## 7. Micro-Interactions

| Element | Interaction | Duration |
|---------|-------------|----------|
| Button press | Scale 0.98, shadow reduce | 100ms |
| Card tap | Slight scale 0.99, ripple | 150ms |
| Input focus | Border color transition | 200ms |
| Toggle segment | Background slide + color fade | 250ms |
| Page transition | Fade + slight slide (e.g. 300ms) | 300ms |
| Success feedback | Checkmark bounce | 400ms |
| Error shake | Horizontal shake ±4px | 300ms |

### Haptic Feedback

- Button tap: light impact
- Toggle change: selection click
- Error: warning/error haptic
- Success: success haptic

---

## 8. Implementation Checklist

### Login
- [ ] Add "Forgot password?" link and screen
- [ ] Add Remember me checkbox + persistence
- [ ] Add social login buttons (Google first)
- [ ] Inline validation with red border + message
- [ ] Loading overlay or button spinner
- [ ] Disabled button state (grey, no shadow)
- [ ] Gradient or illustration background (subtle)
- [ ] 8pt grid spacing
- [ ] Password visibility toggle ✓ (exists)

### Sign Up
- [ ] Password strength indicator (4 levels)
- [ ] Terms & Conditions checkbox
- [ ] Confirm password field ✓ (exists)
- [ ] Inline error states for all fields
- [ ] Back button ✓ (exists)
- [ ] Match Login styling (radius, spacing)

### User Home
- [ ] Personalized greeting with user name
- [ ] Optional search bar
- [ ] Quick action cards with elevation
- [ ] Status card for active emergency
- [ ] Empty states for history/contacts
- [ ] Loading skeletons for quick actions
- [ ] Bottom navigation (if needed)
- [ ] Primary CTA clearly visible

### Global
- [ ] 8pt grid
- [ ] 12–16px radius
- [ ] WCAG AA contrast
- [ ] Focus states on inputs
- [ ] Consistent typography scale

---

## 9. Flutter Implementation Notes

### New Widgets to Create
1. `PasswordStrengthIndicator` – 4-segment bar
2. `SocialLoginButton` – icon + optional label
3. `SkeletonCard` – shimmer placeholder
4. `EmptyState` – illustration + text + CTA
5. `CheckboxWithLabel` – reusable terms checkbox

### Theme Updates
- Add `forgotPassword` route
- Extend `InputDecorationTheme` for focus/error
- Add `CheckboxThemeData` for terms
- Consider `flutter_dotenv` or config for social API keys

### Dependencies to Consider
- `shimmer` or custom for skeleton
- `flutter_svg` for illustrations
- `sign_in_with_apple` / `google_sign_in` for social auth
