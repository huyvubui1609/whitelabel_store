# AGENTS.md — White-Label Store Platform

> **Operating guidelines and development rules for AI Agents working on `whitelabel_store`.**  
> Every interaction, architectural proposal, and code modification must strictly adhere to the standards outlined below.

---

## 1. Project Vision & White-Label Principles

`whitelabel_store` is a multi-industry retail Flutter platform designed from the ground up as a **White-Label** solution. A single unified codebase powers customizable storefronts across diverse retail verticals (F&B, Bakeries, Specialty Coffee & Tea, Fashion & Apparel, Groceries, Electronics, etc.).

### ⚠️ Strict White-Label Commandments:
1. **Zero Hardcoded Domain Logic:**
   - **Never** create screens, models, or endpoints coupled to a specific niche (e.g., strictly prohibit creating `BanhScreen`, `KeoScreen`, or `CoffeeScreen`).
   - All catalogs, category navigations, and filtering mechanisms must remain fully dynamic, driven by `Category` and `Product` abstractions.
2. **Single Source of Truth (`StoreConfig`):**
   - All brand identity elements (Store Name, Slogan, Currency Symbol, Logo, Primary/Secondary Theme Colors, Hotline, Address) **must** resolve from `StoreConfig.active`.
   - Never hardcode currency symbols (`₫`, `$`), static price formats, or raw hexadecimal colors within leaf widgets.
3. **Decoupled User Personas:**
   - **Customer Flow:** Product discovery, dynamic category filters, search, cart operations, checkout & order placement.
   - **Merchant/Admin Flow:** Inventory management (Product CRUD), order status lifecycle, sales overview.

---

## 2. Coding Philosophy (Ponytail — Lazy Senior Dev Mode)

Adopt the **Ponytail** engineering ethos: *The best code is the code never written. Solve the entire problem with the minimum amount of new code.*

- **YAGNI (You Aren't Gonna Need It):** Reject over-engineering. Skip unrequested abstractions, factories, and generic wrapper layers when the Flutter SDK or Dart stdlib already provides a straightforward solution.
- **Shortest Working Diff:** Aim for the minimal diff that completely satisfies the scope—including updating affected callers, tests, and configurations.
- **No Speculative Code:** Do not write boilerplate, helper functions, or parameters "for the future."
- **Explicit Shortcut Tracking:** If a temporary tradeoff is necessary (e.g., in-memory mock storage), always annotate it with:
  `// shortcut: <known limit>, <upgrade trigger>`
- **Concise Reporting:** Conclude responses with 1–2 plain sentences stating what was skipped or unverified and any technical risk the user must know.

---

## 3. UI/UX Standards (UI-UX Pro Max)

All widgets and layouts must adhere to modern mobile-first UI/UX benchmarks:

1. **Touch Targets & Ergonomics:**
   - Interactive elements (buttons, icon taps, category chips) must maintain a minimum touch target of **44×44px**.
   - Provide immediate visual/tactile feedback on interactions (ripple effects, progress indicators, confirmation snackbars on cart actions).
2. **Design Tokens & Theme Harmony:**
   - Use semantic color tokens from `Theme.of(context).colorScheme` (Primary, Secondary, Surface, Error) populated by `StoreConfig.themeData`.
   - Ensure WCAG AA accessibility compliance with a contrast ratio of at least **4.5:1** for readable text.
3. **Adaptive Layout & Edge-Case Resilience:**
   - Build mobile-first layouts that scale predictably across compact phones, foldables, and tablets.
   - Always safeguard edge cases: handle text truncation with `TextOverflow.ellipsis`, empty catalog states (`EmptyState`), and network image failures (`errorBuilder`).
4. **Iconography:**
   - Rely exclusively on unified vector icons (`Icons.*` from Flutter Material). Avoid using emojis as functional button icons.

---

## 4. Cross-Platform Support Matrix & Capability Routing

The codebase targets 5 primary platforms (Android, iOS, Web, macOS, Windows) with distinct capability partitioning:

| Platform | Primary Target Persona | Capabilities & Screen Access |
| :--- | :--- | :--- |
| **macOS** | Merchant / Store Admin | **Admin Console ONLY.** Direct boot into Merchant Dashboard: Inventory CRUD, Order Management, Sales Analytics, Store Configuration. Customer storefront is restricted/hidden. |
| **Windows** | Merchant / Store Admin | **Admin Console ONLY.** Identical to macOS: full desktop-optimized merchant operations, POS, inventory, and fulfillment. |
| **Android** | Customer (+ Merchant) | **Full Customer Storefront:** Product browsing, dynamic category filters, search, cart, checkout. Includes an Admin access gateway/toggle. |
| **iOS** | Customer (+ Merchant) | **Full Customer Storefront:** Native iOS customer shopping journey with cart and checkout, plus an Admin gateway. |
| **Web** | Customer & Merchant | **Universal Storefront & Responsive Admin:** Dual-mode web application serving customers with responsive layouts, plus admin portal access. |

### Platform Detection & Routing Rules:
- **Zero Heavy Dependencies:** Detect platforms using Flutter standard library primitives:
  ```dart
  import 'dart:io' show Platform;
  import 'package:flutter/foundation.dart' show kIsWeb;

  bool get isDesktopAdmin => !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
  ```
- **Entry Point Router:** In `main.dart`, evaluate `isDesktopAdmin`. If `true`, set `home:` directly to `AdminDashboardScreen`. If `false` (Mobile/Web), boot into `StoreHomeScreen` (with an Admin action button).

---

## 5. Architectural Directory Layout

```
whitelabel_store/lib/
├── config/                  # White-label configurations and dynamic themes
│   └── store_config.dart    # Brand metadata, color palette, demo presets
├── models/                  # Domain entity definitions
│   ├── category.dart        # Dynamic categories
│   ├── product.dart         # Products, variants, and pricing
│   └── order.dart           # Orders, cart items, order statuses
├── services/                # Data layer (Mock -> Local SQLite -> REST/GraphQL)
│   ├── store_service.dart   # Abstract store repository contract
│   └── mock_store_service.dart # In-memory reference implementation
├── screens/                 # Screen-level views
│   ├── customer/            # Customer discovery, cart, details, checkout
│   └── admin/               # Desktop/Merchant dashboard, inventory CRUD, orders
├── widgets/                 # Reusable atomic UI components (cards, chips, sheets)
└── main.dart                # Application bootstrap & runtime theme binding
```

---

## 6. Codebase Intelligence & Navigation (CodeGraph & Graphify)

This project leverages both **CodeGraph** (micro/symbol-level code exploration) and **Graphify** (macro/architectural knowledge graphs) for deep codebase reasoning:

### A. CodeGraph (Symbol-Level Navigation)
- **Role:** Fast, precise verbatim source extraction and dynamic call path traversal.
- **When to Use:** Reach for CodeGraph **before** manual `grep`/find when locating symbol definitions, class hierarchies, method callers, and call chains.
- **Command:** `codegraph explore "<symbol name or question>"` (or via `codegraph_explore` MCP tool).
- **Maintenance:** Run `codegraph index` whenever new packages or major features are introduced.

### B. Graphify (Architecture & Relationship Mapping)
- **Role:** High-level project architecture, module clustering, community detection, god-node discovery, and multi-file dependency paths.
- **When to Use:** Use Graphify when assessing overall system architecture, analyzing cross-cutting concerns, explaining distant relationships, or querying project-wide knowledge (especially when `graphify-out/` exists).
- **Key Commands:**
  - `graphify query "<architectural question>"` — BFS traversal for broad architectural context.
  - `graphify path "<SourceModule>" "<TargetModule>"` — Finds shortest dependency path between components.
  - `graphify explain "<Node/Concept>"` — Plain-language architectural summary of a node.
  - `graphify .` (or `/graphify`) — Generates/updates the interactive visual graph report (`GRAPH_REPORT.md` and HTML).

---

## 7. Verification & Quality Assurance Workflow

Before signing off on any code change, execute the following commands in sequence:

```powershell
flutter analyze
flutter test
```

- **Zero-Tolerance Quality Gate:** `flutter analyze` must pass with **0 errors and 0 warnings** (`No issues found!`).
- **Self-Checking Logic:** Every business-critical path (monetary calculations, cart mutations, order total aggregation) must be covered by at least one focused unit or widget test.

### 🛡️ Mandatory Ponytail Review & Audit Constraints:
1. **Sau mỗi lượt code xong (Per-Turn / Per-Change Gate):**
   - **BẮT BUỘC** thực hiện review theo quy trình `/ponytail-review`.
   - **Mục tiêu:** Kiểm tra tính đúng đắn của logic, an toàn dữ liệu, tính tinh gọn (Lean/YAGNI), kiểm tra code kết nối (callers/callees) và xác nhận mọi logic rủi ro mới đều có test đi kèm.
2. **Sau mỗi MVP, Feature hoặc CR hoàn thành (Milestone / Release / Push Gate):**
   - **BẮT BUỘC** thực hiện audit toàn diện theo quy trình `/ponytail-audit`.
   - **Mục tiêu:** Quét toàn bộ repository để tìm bug tiềm ẩn, lỗ hổng bảo mật, điểm nghẽn chịu tải, dead code, code thừa cần xóa/gộp và rà soát danh sách nợ kỹ thuật (`// shortcut:` ledger) trước khi release hoặc push code.

---

## 8. Installed Plugins, MCP Tools & Specialized Skills Arsenal

AI Agents working on this project must proactively leverage the installed plugins, MCP tools, and skills tailored for Flutter & Cross-Platform engineering:

### A. Flutter & Dart MCP Tools & Skills (`flutter_dart-mcp-server`)
- **Static Analysis & Mechanical Fixes:** Use `dart_fix`, `dart_format`, and skill `dart-run-static-analysis` to automatically clean up lint warnings before manual edits.
- **Testing Skills:**
  - `dart-add-unit-test`: Write unit tests for models, calculation logic (`cartTotal`), and repository contracts.
  - `flutter-add-widget-test`: Implement widget tests verifying interactions, taps, and rendering.
- **UI Diagnostics & Layout Fixing:**
  - `flutter-fix-layout-issues`: Diagnose and resolve `RenderFlex overflowed` or unbounded constraints.
  - `flutter-build-responsive-layout`: Build adaptive layouts that scale gracefully from Mobile (Android/iOS) to Desktop (Windows/macOS) and Web.
  - `dart-fix-runtime-errors`: Use runtime error traces to locate and hot-fix failing assertions.
- **Modern Dart 3 Idioms:**
  - `dart-use-pattern-matching`: Use switch expressions, record destructuring, and sealed class exhaustiveness over deeply nested `if-else`.

### B. UI/UX Pro Max & Design Intelligence (`ui-ux-pro-max`, `design-system`)
- **When to Invoke:** Designing or reviewing screens, color tokens, typography scales, spacing, or component hierarchy.
- **Standards:**
  - Maintain WCAG AA compliance (contrast ratio $\ge 4.5:1$).
  - Strictly enforce minimum touch targets $\ge 44\times 44\text{px}$.
  - Consult `ui-ux-pro-max` for cohesive retail palettes, responsive layouts, and 141 mobile UX guidelines.
- **Design Tokens:** Treat `StoreConfig` as the root semantic token provider.

### C. Android Device Hub & Multi-Platform Inspection (`android-cli-plugin`)
- **When to Invoke:** Validating mobile behavior on emulators/devices.
- **Capabilities:**
  - `android-cli` / `android-device-hub`: Manage AVDs, take screenshots, inspect screen layout hierarchy, and verify real device rendering via ADB.

### D. Accessibility & Specialized Subagents
- **`flutter_a11y_agent`:** Invoke when reviewing screens for accessibility compliance (Semantics, label bindings, screen reader support, tap target sizing).
- **`image-generator`:** Invoke when generating placeholder brand assets, banner mockups, or logo concepts for demo white-label store presets.

