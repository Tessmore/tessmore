# Book: Domain-Driven Design (Eric Evans)

> **Scope:** notes on Part I, *Putting the Domain Model to Work* (Chapters 1–4); Chapter 6, *The Life Cycle of a Domain Object* (Aggregates, Factories, Repositories) from Part II; and Chapter 14, *Maintaining Model Integrity* (Bounded Context, Context Map and the relationship patterns) from Part IV. Chapters 1–4 are about the *philosophy* of modeling — why a model matters, how a team builds one together, and how it binds to code. Chapter 6 is the tactical side (§5); Chapter 14 is the strategic side (§6). §7 applies the strategic patterns to a case from our own work — importing patient files from HIS EDI messages. Chapter 5 (Entities, Value Objects, Services, Modules) and Chapter 15 (Distillation / Core Domain) aren't covered yet.

The central thesis of these chapters: **the heart of software for a complex domain is a *model* — a rigorously selected, organized abstraction of domain knowledge — and the model's value comes entirely from how tightly it is bound to a shared language and to the running code.** A model that lives only in a diagram, or only in an analyst's head, is worthless. Three moves make modeling effective:

1. **Bind the model to the implementation** — the same concepts drive the design and the code.
2. **Cultivate a Ubiquitous Language** rooted in the model and spoken by developers *and* domain experts.
3. **Crunch knowledge continuously** — modeling is an ongoing conversation, not an up-front phase.

These line up closely with the other two books. Where Beck argues *code is communication* and Ousterhout argues *fight complexity by hiding it behind deep modules*, Evans argues *the code should communicate a domain model, and that model is the thing worth getting right.* (Full correlation table at the end.)

---

## 1. Ingredients of Effective Modeling

> **Anecdote — the Monty Python editor.** The editor judged the clips on whether they were technically *clean* — nobody walking into shot, good lighting — not on whether the comedy in the shot actually landed.

The lesson for modeling: a model (or a codebase) can be technically tidy and still miss the point. Optimizing for surface correctness while losing the thing that makes the domain *work* is the same trap Ousterhout warns about when a "too complete" UML diagram buries meaning in detail — you can't see the forest for the trees (see §2 below).

### What made modeling succeed

1. **Binding the model and the implementation.**
   - Build a prototype early.
   - Expand it — or rebuild it — as you gain new knowledge.
2. **Cultivating a language based on the model.** Keep track of the names used in the software and in the real world, and how they map to each other.
3. **Developing a knowledge-rich model.** The objects had behavior and enforced rules. The model wasn't just a data schema; it was integral to solving a complex problem — it captured knowledge of various kinds.
   - → Exactly Beck's *Hide Data, Expose Behavior* and *Classes Protect Invariants*, and Ousterhout's *Information Hiding* (§5): a class models a domain concept and owns its rules, instead of being a bag of public fields.
4. **Distilling the model.** Concepts were added as the model matured, but — equally important — dropped when they stopped being useful or central. When an unneeded concept was entangled with a needed one, a new model was found that separated the essential concept so the rest could be discarded.
   - → Ousterhout §4: *a module should become deeper over time, not wider.* Distillation **is** deepening the model.
5. **Brainstorming and experimenting.**

### Why waterfall fails

> In the old waterfall method, the business experts talk to the analysts, and analysts digest and abstract and pass the result along to the programmers, who code the software. This approach fails because it completely lacks feedback.

> If programmers are not interested in the domain, they learn only what the application should do, not the principles behind it.

**Knowledge crunching** is the alternative — a continuous loop instead of a one-way handoff:

> The interaction between team members changes as all members crunch the model together. The constant refinement of the domain model forces the developers to learn the important principles of the business they are assisting, rather than to produce functions mechanically.

> The early work was essential. Key model elements were retained, but more important, that work set in motion the process of knowledge crunching that made all subsequent work effective.

→ This is the same loop Ousterhout calls **Continuous Refinement** (§4): *"design is a continuous conversation between developers, domain experts, and the evolving business."* Evans names the *input* to that loop (domain knowledge); Ousterhout names the *output* (progressively deeper modules). Same activity from two angles.

### Communicating intent — make the rule a named concept

The book's shipping example: overbooking is allowed up to 110% of a voyage's capacity. Buried inline, that rule is invisible:

```ts
// The rule has no name, can't be reused, and can't be vetted by a domain expert
if (voyage.bookedCargoSize() + cargo.size() > voyage.capacity() * 1.1) {
  // reject the booking
}
```

Promote it to a domain object:

```ts
if (!overbookingPolicy.isAllowed(cargo, voyage)) {
  // reject the booking
}
```

- The rule becomes a *thing with a name* (`OverbookingPolicy`) that a domain expert can recognize, discuss, and validate.
- The `*Policy` suffix signals "this is a business rule," and the rule now lives in one place — found, reused, documented, and tested once.

→ Three-way correlation:
- **Beck, *Expressive Conditionals* / *Names Reveal Purpose*:** the inline boolean becomes a named, intention-revealing call.
- **Ousterhout §3, *Strategic Programming*:** an inline conditional with a magic `1.1` is the *tactical* fix; a `Policy` object you can swap and extend is the *strategic* one (cf. his `PriceStrategy`). The 110% / `1.1` is also a textbook case for a named constant or a *why* comment — see Ousterhout's `VAT_RATE` (§3.2, §7).

---

## 2. Communication and the Use of Language — the Ubiquitous Language

> With a conscious effort by the team, the domain model can provide the backbone for that common language.

The model is not just a design artifact; it's the **vocabulary the whole team speaks** — in conversation, in documents, and in code.

> Try speaking out loud. Listen to [the] jargon/technical words used. See if we are talking about the same things.

> When people are talking, they naturally discover differences in interpretation and the meaning of their words, and they naturally resolve those differences. They find rough spots in the language and smooth them out.

> Play with the model as you talk about the system. Describe scenarios out loud using the elements and interactions of the model, combining concepts in ways allowed by the model. Find easier ways to say what you need to say, and then take those new ideas back down to the diagrams and code.

> When domain experts use this LANGUAGE in discussions with developers or among themselves, they quickly discover areas where the model is inadequate for their needs or seems wrong to them. The domain experts (with the help of the developers) will also find areas where the precision of the model-based language exposes contradictions or vagueness in their thinking.

One constraint: extensions to the language are fine, but —

> These dialects should not contain alternative vocabularies for the same domain that reflect distinct models.

→ This is the domain-level version of Beck's entire **Communication** value. Beck: *names are the highest-leverage skill; `user.suspend()` beats `user.updateStatus(1)`.* Evans adds the missing constraint: the name must come from — and feed back into — the **shared domain language**, not just be locally clear. A name that reads well to a developer but isn't a term the domain expert uses is a missed chance to align the model. It's also Ousterhout's **Designing for Obviousness** (§6) raised to the team level: code should read like prose *to everyone*, the business included.

### On diagrams

UML may not be the best tool, but a page / whiteboard with the key entities and relationships keeps people focused.

> Everyone will share a view of the relationships between the objects and, significantly, the objects' names. The spoken discussion can be more effective with this aid.

The failure mode is over-completeness:

> Too complete because people feel they have to put all the objects that they are going to code into a modeling tool. With all that detail, no one can see the forest for the trees.

> A UML diagram cannot convey two of the most important aspects of a model: the meaning of the concepts it represents, and what the objects are meant to do.

> Diagrams are a means of communication and explanation, and they facilitate brainstorming. They serve these ends best if they are minimal. Comprehensive diagrams of the entire object model fail to communicate or explain; they overwhelm the reader with detail and they lack meaning.

> The vital detail about the design is captured in the code. A well-written implementation should be transparent, revealing the model underlying it.

→ "Minimal diagram, meaning lives in the code" is Ousterhout's **deep module** idea applied to documentation: the diagram is a *narrow interface* (the few concepts and relationships that matter); the *deep implementation* is the code. And "a well-written implementation should be transparent, revealing the model" is Beck's thesis verbatim — **code is communication** — and Ousterhout §6, code that *communicates intent*. (Where a diagram or constant genuinely can't carry the *why*, that's the job of a comment — Ousterhout §7.)

---

## 3. Binding Model and Implementation — Model-Driven Design

> The pure analysis model even falls short of its primary goal of understanding the domain, because crucial discoveries always emerge during the design/implementation effort.

A model you can't — or don't — implement faithfully is a fiction. Insisting that *the* model is the one expressed in code is what keeps it honest.

### Object design that expresses the model

> The real breakthrough of object design comes when the code expresses the concepts of a model.

> Of course, if there were only one operation (as in the example), the script-based approach might be just as practical. But in reality, there were 20 or more. The MODEL-DRIVEN DESIGN scales easily and can include constraints on combining rules and other enhancements.

→ "One operation → a script is fine; 20+ → you need a model" is precisely Ousterhout's **tactical vs strategic** (§3) and Beck's *don't build for hypothetical futures*: the model earns its complexity once the domain is genuinely complex, not before.

### Don't fake a model in the UI

> Suppose a user tries to store a Favorite and types the following name for it: "Laziness: The Secret to Happiness". An error message will say: "A filename cannot contain any of the following characters: \ / : * ? " < > | ". What filename? On the other hand, if the Web page title already contains an illegal character, Internet Explorer will just quietly strip it out. The loss of data may be benign in this case, but not what the user would have expected. Quietly changing data is completely unacceptable in most applications.

> But trying to create in the UI an illusion of a model other than the domain model will cause confusion unless the illusion is perfect.

The point: leaking an implementation concept (a *filename*) into a place the user thinks of as a *title* breaks the model — and silently "fixing" the mismatch is worse than failing loudly.

→ Ousterhout's **information leakage** (§1.1) and **make illegal states unrepresentable** (§6): the model should make the bad state impossible, not paper over it after the fact. Beck's *Classes Protect Invariants* says the same at the object level — reject the invalid input at the boundary instead of mangling it. (And note the throw-vs-`Result` rule both books share: an illegal character in user-supplied input is an *expected boundary failure* → return a `Result`/validation error, don't silently mutate and don't crash.)

---

## 4. Isolating the Domain — Layered Architecture

Chapter 4 is about keeping the model from dissolving into the plumbing. Domain logic tends to get tangled with UI, persistence, and messaging — and once that happens you can no longer reason about the model on its own.

The classic layering:

| Layer | Responsibility |
| :--- | :--- |
| **User Interface / Presentation** | Show information; interpret the user's commands. |
| **Application** | Thin coordination of tasks; **no business rules**. Knows *what* to do, delegates *how*. |
| **Domain** | The model — concepts, rules, state. **The heart of the software.** |
| **Infrastructure** | Persistence, messaging, external services — the technical means. |

The rule that makes it work: **dependencies point inward, toward the domain.** The domain layer knows nothing about the UI, the database, or the framework.

→ This is the **most direct correlation across all three books:**
- **Beck, *Isolate Technical Details*:** "Keep domain code free from infrastructure concerns... swap any of them out without rewriting business logic." His `UserService` vs the raw HTTP-handler example *is* Evans's Application/Domain split.
- **Ousterhout §8, *Designing for Change* (DIP):** the domain depends on an *interface* (`NotificationSender`, `PaymentMethod`, `UserRepository`); infrastructure implements it. The arrow points at the abstraction, so email/SMS/Slack/Postgres are swappable and the domain never changes.

Worth noticing: Beck's `Money`, `Booking`, and `EmailAddress` value objects, his `Entity<T>` base class, and his `OrderPlacedEvent` are themselves **DDD tactical patterns** (Value Object, Entity, Domain Event). Part I sets up the philosophy that those later-chapter patterns implement — the two books are reading the same map from opposite ends.

### The Smart UI "Anti-Pattern"

Evans is careful here: putting all the logic directly in the UI (data-bound forms, business rules in event handlers) is a *legitimate* choice for a simple application with a short life and a junior team — it's fast and demands little skill. It becomes an **anti-pattern** the moment the domain is complex: rules get copy-pasted across screens, there's no model to reuse or reason about, and behavior can't be tested away from the UI.

→ Ousterhout's **tactical programming** (§3) and a **shallow module** (§2) by another name: quick now, but every new rule leaks across the UI and complexity compounds. Beck's *Avoid Static Methods* / "procedural code in disguise" warning points at the same smell — logic with no domain object to live on.

---

## 5. The Life Cycle of a Domain Object — Aggregates, Factories, Repositories

Chapter 6 shifts from *what the model is* to *how model objects live*: they get created, they change state while holding relationships to other objects, they get persisted and reconstituted, and eventually they are deleted or archived. Two problems appear along the way — **keeping integrity** through all those changes, and **not letting the life-cycle plumbing swamp the model**. Three patterns address them:

| Pattern | Life-cycle stage | Job |
| :--- | :--- | :--- |
| **Aggregate** | The whole life | Draw the boundary within which consistency is guaranteed. |
| **Factory** | Beginning | Create (or reconstitute) a complex object/Aggregate in a valid state. |
| **Repository** | Middle and end | Find, retrieve and store whole Aggregates; hide the persistence mechanism. |

### Aggregates — a boundary of consistency

> An AGGREGATE is a cluster of associated objects that we treat as a unit for the purpose of data changes. Each AGGREGATE has a root and a boundary.

An Aggregate isn't a database table or a TypeScript class — it is a **consistency boundary**. Three ideas define it:

1. **Aggregate Root.** One Entity is the single entry point to the cluster (e.g. `Order`). Nothing outside the boundary may hold a direct reference to internal objects; the root hands out only transient references or copies.
2. **Invariants.** Business rules that must *always* be true (*"an order total cannot exceed $10,000"*, *"a line item needs a positive quantity"*). Rules *within* an Aggregate are enforced at the end of every transaction; rules that span Aggregates may be eventually consistent.
3. **Transaction boundary.** Changes to any part of the Aggregate are saved or rejected as one atomic unit.

> Cluster the ENTITIES and VALUE OBJECTS into AGGREGATES and define boundaries around each. Choose one ENTITY to be the root of each AGGREGATE, and control all access to the objects inside the boundary through the root.

> Invariants, which are consistency rules that must be maintained whenever data changes, will involve relationships between members of the AGGREGATE. Any rule that spans AGGREGATES will not be expected to be up-to-date at all times. [...] But the invariants applied within an AGGREGATE will be enforced with the completion of each transaction.

#### DDD Aggregate vs. TypeORM Entity

The two are routinely confused. A TypeORM `@Entity()` is a data-mapper class bound to a table; a DDD Aggregate encapsulates **business logic and state mutations**. Here is a pure domain Aggregate Root (`Order`) and its child Value Object (`OrderLineItem`) — no ORM decorators, and it enforces its own invariants:

```ts
// Value Object (immutable)
export class OrderLineItem {
  constructor(
    public readonly productId: string,
    public readonly unitPrice: number,
    public readonly quantity: number
  ) {
    if (quantity <= 0) {
      throw new Error("Line item quantity must be greater than zero.");
    }
  }

  get subtotal(): number {
    return this.unitPrice * this.quantity;
  }
}

type OrderStatus = 'DRAFT' | 'SUBMITTED' | 'CANCELLED';

// Aggregate Root
export class Order {
  private _items: OrderLineItem[] = [];
  private _status: OrderStatus = 'DRAFT';

  constructor(
    public readonly id: string,
    public readonly customerId: string
  ) {}

  // Only a read-only view leaves the boundary — outsiders can't mutate the internals
  get items(): ReadonlyArray<OrderLineItem> {
    return this._items;
  }

  get status(): OrderStatus {
    return this._status;
  }

  get totalAmount(): number {
    return this._items.reduce((sum, item) => sum + item.subtotal, 0);
  }

  // Business action that maintains the Aggregate's invariants
  public addLineItem(productId: string, unitPrice: number, quantity: number): void {
    if (this._status !== 'DRAFT') {
      throw new Error("Cannot add items to an order that is no longer in DRAFT state.");
    }

    const newItem = new OrderLineItem(productId, unitPrice, quantity);
    this._items.push(newItem);

    // Invariant: max order limit
    if (this.totalAmount > 10000) {
      this._items.pop(); // revert
      throw new Error("Order total cannot exceed $10,000 in a single order.");
    }
  }

  public submit(): void {
    if (this._items.length === 0) {
      throw new Error("Cannot submit an empty order.");
    }
    this._status = 'SUBMITTED';
  }
}
```

Note what's absent: there is no `OrderLineItemRepository`, no `setStatus()`, no public `items` array. The line items are reachable *only* through `Order`, and the only way to change them is through a business action whose name comes from the Ubiquitous Language (§2).

→ This is where the philosophy of Part I becomes a concrete rule:
- **Beck, *Classes Protect Invariants* / *Hide Data, Expose Behavior*:** the Aggregate *is* the invariant-protecting class, scaled up from one object to a cluster. `order.addLineItem(...)` instead of `order.items.push(...)` is exactly his `user.suspend()` over `user.updateStatus(1)`.
- **Ousterhout §5, *Information Hiding* / deep modules:** the root is a **narrow interface** (a handful of business actions) over a **deep implementation** (the rules, the children, the state machine). Letting outsiders reference `OrderLineItem` directly is *information leakage* (§1.1) — every caller now has to know the rules too.
- **Ousterhout §6, *make illegal states unrepresentable*:** a `SUBMITTED` order with zero items simply cannot be constructed through the public surface.

### Factories — the beginning of the life cycle

> Shift the responsibility for creating instances of complex objects and AGGREGATES to a separate object, which may itself have no responsibility in the domain model but is still part of the domain design. Provide an interface that encapsulates all complex assembly and that does not require the client to reference the concrete classes of the objects being instantiated. Create entire AGGREGATES as a piece, enforcing their invariants.

> Each creation method is atomic and enforces all invariants of the created object or AGGREGATE.

Two requirements: the creation method is **atomic** (you get a valid object or an error, never a half-built one), and it **doesn't expose concrete classes** the client shouldn't know about. A factory can be a standalone class, a static method on the root, or a method on another Aggregate (`customer.placeOrder()`).

```ts
export class OrderFactory {
  public static createNewOrder(customerId: string): Order {
    const orderId = crypto.randomUUID();
    return new Order(orderId, customerId);
  }
}
```

**Reconstitution is a different kind of creation.** Evans is explicit that a factory used to rebuild an object from storage behaves differently from one creating a *new* object: it does not assign a new identity, and it must not apply the rules of *new* creation.

> A FACTORY reconstituting an object will handle violation of an invariant differently. During creation of a new object, a FACTORY should simply balk when an invariant isn't met, but a more flexible response may be necessary in reconstitution.

In practice this means the Repository should *not* rebuild an `Order` by replaying `addLineItem()` — that would re-run the *"only in DRAFT"* rule and reject every already-submitted order, and it would lose the stored status. Give the Aggregate a dedicated reconstitution path that bypasses business-action checks but still produces a structurally valid object:

```ts
export class Order {
  // ...

  /** Rebuild from persisted state. Not a business action — no new identity, no DRAFT-only checks. */
  public static reconstitute(
    id: string,
    customerId: string,
    status: OrderStatus,
    items: OrderLineItem[]
  ): Order {
    const order = new Order(id, customerId);
    order._items = [...items];
    order._status = status;
    return order;
  }
}
```

→ **Beck, *Complete Constructor* / *Factory Method*:** an object should be fully valid the moment it exists; use a named factory method when construction needs more expressiveness than `new` gives you. **Ousterhout §3, *Strategic Programming*:** a factory is a small up-front investment that pays back every time creation logic changes in one place instead of at every `new`.

### Repositories — the middle and end of the life cycle

> For each type of object that needs global access, create an object that can provide the illusion of an in-memory collection of all objects of that type. Set up access through a well-known global interface. Provide methods to add and remove objects [...] Provide methods that select objects based on some criteria [...] Provide REPOSITORIES only for AGGREGATE roots that actually need direct access.

A Repository is the **illusion of an in-memory collection** of Aggregate Roots. Its contract:

- It deals **only with Aggregate Roots**. You never create a repository for internal entities or value objects — there is no `OrderLineItemRepository`. You save and load the whole `Order` as one unit.
- It **hides the persistence technology**. The domain sees `IOrderRepository`; whether TypeORM, raw SQL or an in-memory map sits behind it is an infrastructure decision.
- **Transaction control stays with the client** (the Application layer, §4) — the Repository doesn't commit on its own.

> Leave transaction control to the client. Although the REPOSITORY will insert into and delete from the database, it will ordinarily not commit anything.

#### Mapping TypeORM to a domain Repository

The **DDD Repository interface** lives in the domain; the **TypeORM implementation** lives in infrastructure (§4 — dependencies point inward):

```ts
import { Repository as TypeOrmRepository } from 'typeorm';
import { OrderEntity } from './infrastructure/typeorm/OrderEntity';
import { Order } from './domain/Order';
import { OrderLineItem } from './domain/OrderLineItem';

// 1. Domain-side Repository interface — the only thing the domain knows about
export interface IOrderRepository {
  findById(id: string): Promise<Order | null>;
  save(order: Order): Promise<void>;
}

// 2. Infrastructure implementation using TypeORM under the hood
export class TypeOrmOrderRepository implements IOrderRepository {
  constructor(private readonly typeOrmRepo: TypeOrmRepository<OrderEntity>) {}

  async findById(id: string): Promise<Order | null> {
    const dbEntity = await this.typeOrmRepo.findOne({
      where: { id },
      relations: ['items'],
    });

    if (!dbEntity) return null;

    // Reconstitute the Aggregate from the DB row — via the reconstitution factory, not business actions
    return Order.reconstitute(
      dbEntity.id,
      dbEntity.customerId,
      dbEntity.status,
      dbEntity.items.map(i => new OrderLineItem(i.productId, i.unitPrice, i.quantity))
    );
  }

  async save(order: Order): Promise<void> {
    // Map Aggregate state to the DB data structure
    const dbEntity = {
      id: order.id,
      customerId: order.customerId,
      status: order.status,
      totalAmount: order.totalAmount,
      items: order.items.map(item => ({
        productId: item.productId,
        unitPrice: item.unitPrice,
        quantity: item.quantity,
      })),
    };

    // Save the entire Aggregate atomically
    await this.typeOrmRepo.save(dbEntity);
  }
}
```

→ **Ousterhout §8, *Designing for Change* (DIP)** — the `UserRepository` interface already cited in §4 is exactly this pattern. **Beck, *Isolate Technical Details*:** the domain never imports `typeorm`. And the "illusion of a collection" framing is a deep-module move (§5): `findById`/`save` is a tiny interface over the whole complexity of ORM mapping, lazy loading and SQL.

### How everything works together

The Application layer (§4) coordinates the three across the life cycle, and owns the transaction:

```ts
async function handleCreateAndSubmitOrder(
  customerId: string,
  orderRepo: IOrderRepository
) {
  // 1. FACTORY — beginning of the life cycle
  const order = OrderFactory.createNewOrder(customerId);

  // 2. AGGREGATE — business invariants enforced by the domain object itself
  order.addLineItem("prod-101", 150.00, 2);
  order.addLineItem("prod-202", 50.00, 1);
  order.submit();

  // 3. REPOSITORY — middle/end of the life cycle (persistence)
  //    The root and all its line items are saved as one consistency boundary
  await orderRepo.save(order);
}
```

Note the layering rule from §4 holding: the handler *knows what to do* (create, add, submit, save) and *delegates how* — no business rule lives here.

### Summary of concepts

| DDD Pattern | Role | TypeORM mapping |
| :--- | :--- | :--- |
| **Aggregate Root** | Owns the consistency boundary and enforces business invariants. | Pure domain class (or a TypeORM Entity wrapped with domain methods). Not the `@Entity()` itself. |
| **Factory** | Encapsulates complex or invariant-heavy creation; separate path for reconstitution. | Factory functions or static methods returning the Aggregate Root. |
| **Repository** | Collection-like access to retrieve/store *whole* Aggregates; hides persistence. | Domain interface implemented with TypeORM `Repository` / `EntityManager` in the infrastructure layer. |

---

## 6. Maintaining Model Integrity — Bounded Contexts and the Context Map

Chapter 14 opens Part IV (*Strategic Design*) and confronts a fact the earlier chapters quietly assumed away: on any real project there is **more than one model**. Different teams, different subsystems, a legacy database, a third-party API — each carries its own implicit model, and they will not agree.

> Total unification of the domain model for a large system will not be feasible or cost-effective.

The instinct is to force one grand unified model on everyone. Evans says this fails: the model gets watered down to the least common denominator, teams step on each other, and nobody can keep the whole thing in their head. The alternative is to **make the boundaries explicit** and then **choose deliberately** how the models on either side relate. Internal consistency of *each* model matters more than global uniformity.

The failure modes when boundaries are *not* explicit:

> **Duplicate concepts** means that there are two model elements (and attendant implementations) that actually represent the same concept. [...] **False cognates** is the case when two people who are using the same term (or implemented object) think they are talking about the same thing, but really are not.

A false cognate is the Ubiquitous Language (§2) silently forking: two teams say *Customer*, mean different things, and the code ends up with one class trying to be both.

The chapter's patterns fall in two groups:

| Group | Patterns | Purpose |
| :--- | :--- | :--- |
| **Keep one model coherent** | Bounded Context, Continuous Integration | Define where a model applies and keep it unified inside that line. |
| **Relate models to each other** | Context Map; then Shared Kernel, Customer/Supplier, Conformist, Anticorruption Layer, Separate Ways, Open Host Service, Published Language | Make every relationship between models an explicit, chosen one. |

### Bounded Context — where a model applies

> Explicitly define the context within which a model applies. Explicitly set boundaries in terms of team organization, usage within specific parts of the application, and physical manifestations such as code bases and database schemas. Keep the model strictly consistent within these bounds, but don't be distracted or confused by issues outside.

> A BOUNDED CONTEXT delimits the applicability of a particular model so that team members have a clear and shared understanding of what has to be consistent and how it relates to other CONTEXTS.

A Bounded Context is not a Module (that's a *packaging* decision inside one model); it is the **scope of a model's validity**. Inside it, every term has exactly one meaning and every invariant holds. Outside it, the same word may legitimately mean something else.

The classic false cognate, made explicit — *Customer* in Sales is not *Customer* in Support:

```ts
// sales/Customer.ts — BOUNDED CONTEXT: Sales
// What Sales needs to know: can we sell to them, and how much?
export class Customer {
  constructor(
    public readonly id: CustomerId,
    private creditLimit: Money,
    private outstandingBalance: Money
  ) {}

  canPlaceOrder(orderTotal: Money): boolean {
    return this.outstandingBalance.add(orderTotal).isLessThanOrEqual(this.creditLimit);
  }
}

// support/Customer.ts — BOUNDED CONTEXT: Support
// What Support needs to know: what have they bought, and how are they doing?
export class Customer {
  constructor(
    public readonly id: CustomerId,
    private openTickets: Ticket[],
    private satisfactionScore: number
  ) {}

  isAtRisk(): boolean {
    return this.openTickets.length > 3 || this.satisfactionScore < 6;
  }
}
```

Both are correct. Neither should absorb the other's attributes. Once the contexts are named (*Sales*, *Support*) those names join the Ubiquitous Language — "the Sales Customer" — and the false cognate stops being a trap. The boundary is also **physical**: separate directories or packages, separate schemas, ideally separate deployables, so the two `Customer` classes cannot accidentally be imported into each other's code.

→ **Ousterhout §5, *Information Hiding*, at the scale of a whole subsystem:** a Bounded Context is the largest *deep module* — a narrow, explicit set of contact points over a large, internally consistent implementation. Leaking one context's concepts into another is **information leakage (§1.1)** in its most expensive form. **Beck, *Names Reveal Purpose*:** a name only reveals purpose relative to a context; naming the context is what makes `Customer` unambiguous.

### Continuous Integration — keeping one model unified

Even *within* one context, a model fragments if people work in isolation: two developers add overlapping concepts, or the same term drifts in meaning between them.

> Institute a process of merging all code and other implementation artifacts frequently, with automated tests to flag fragmentation quickly. Relentlessly exercise the UBIQUITOUS LANGUAGE to hammer out a shared view of the model as the concepts evolve in different people's heads.

Two halves, both necessary: **integrate the code** (merge often, run the tests) *and* **integrate the concepts** (talk, use the language, notice when it forks). CI in the build-pipeline sense is only the first half.

→ This is the same loop as *knowledge crunching* (§1) and Ousterhout's **§4 Continuous Refinement** — but now framed as *maintenance*: the model must be re-unified continually or it silently splits.

### Context Map — the whole picture, honestly

> Identify each model in play on the project and define its BOUNDED CONTEXT. This includes the implicit models of non-object-oriented subsystems. Name each BOUNDED CONTEXT, and make the names part of the UBIQUITOUS LANGUAGE. Describe the points of contact between the models, outlining explicit translation for any communication and highlighting any sharing.

The Context Map is a description of **what is**, not what should be. It names every model (including the legacy database and the vendor API that nobody thinks of as "a model") and states, for every relationship, which pattern below governs it. Drawing it is usually the moment a team discovers that two contexts are entangled with no explicit translation at all.

```
  ┌─────────────┐   Shared Kernel    ┌─────────────┐
  │    Sales    │◀──────(Money,──────▶│  Invoicing  │
  │             │    CustomerId)     │             │
  └──────┬──────┘                    └──────┬──────┘
         │ Customer/Supplier                │ Conformist
         ▼                                  ▼
  ┌─────────────┐                    ┌─────────────┐
  │  Shipping   │                    │  Payment    │
  │ (Open Host, │                    │  Provider   │
  │  Published  │                    │  (external) │
  │  Language)  │                    └─────────────┘
  └─────────────┘
         ▲
         │ Anticorruption Layer
  ┌──────┴──────┐
  │ Legacy ERP  │
  └─────────────┘
```

### The relationship patterns

Evans orders these roughly from *most* shared / *most* coordination to *least*. Picking one is a **team and organizational** decision as much as a technical one: the pattern must match how much control you actually have over the other side.

#### Shared Kernel

> Designate some subset of the domain model that the two teams agree to share. [...] This explicitly shared stuff has special status, and shouldn't be changed without consultation with the other team.

Keep it *small*. Typically it's a handful of Value Objects and identifiers both contexts genuinely mean the same thing by:

```ts
// shared-kernel/index.ts — owned jointly by Sales and Invoicing.
// Rule: no change without both teams agreeing; both test suites run on every change.
export class Money { /* amount + currency, arithmetic, comparison */ }
export class CustomerId { constructor(public readonly value: string) {} }
```

The danger is *scope creep*: every convenient class gets pulled in, and the kernel becomes a de-facto unified model with all the coordination cost that implies.

→ **Ousterhout §2:** a shared kernel that keeps growing is a *wide, shallow* interface between two teams — every addition is an extra coupling point. The discipline is the same as for any module: keep the interface narrow.

#### Customer/Supplier Development Teams

**The situation.** Two contexts where one clearly *feeds* the other. *Upstream* is whoever produces the thing; *downstream* is whoever consumes it. The direction is set by the data flow, not by which team is bigger or more important. Without an explicit arrangement, one of two things goes wrong:

> The freewheeling development of the upstream team can be cramped if the downstream team has veto power over changes, or if procedures for requesting changes are too cumbersome. The upstream team may even be inhibited, worried about breaking the downstream system. Meanwhile, the downstream team can be helpless, at the mercy of upstream priorities.

Both failure modes come from the same cause: the dependency exists in the code but not in anyone's *plan*. The downstream team's needs arrive as favours asked in a hallway; the upstream team's changes arrive as surprises in production.

**The pattern.**

> Establish a clear customer/supplier relationship between the two teams. In planning sessions, make the downstream team play the customer role to the upstream team. Negotiate and budget tasks for downstream requirements so that everyone understands the commitment and schedule. Jointly develop automated acceptance tests that will validate the interface expected. Add these tests to the upstream team's test suite, to be run as part of its continuous integration. This testing will free the upstream team to make changes without fear of side effects downstream.

Read as four moves:

| Move | What it changes |
| :--- | :--- |
| **1. Name the roles.** Upstream = *supplier*, downstream = *customer*. | The dependency becomes a relationship people can talk about — it's on the Context Map, not just in the import graph. |
| **2. Customer in the room at planning.** The downstream team brings its requirements to the *upstream* team's planning session, as a customer would. | Downstream needs enter the upstream backlog through the front door, at the same moment as everything else the upstream team is deciding. |
| **3. Negotiate and budget.** The upstream team estimates the work and sets aside capacity for it; the downstream team prioritises within that capacity. | A favour becomes a *commitment with a date*. The cost of serving downstream is visible to both teams and to management. The customer, in turn, cannot demand everything — a budget forces them to rank. |
| **4. Acceptance tests as the contract, run upstream.** The two teams write tests together that pin down what downstream relies on; the tests live in the *upstream* suite and run in *upstream* CI. | The interface is now executable, not tribal knowledge. Upstream can refactor freely: if the tests pass, downstream is safe; if they fail, upstream finds out before downstream does. |

Why "budget" is the load-bearing word: without it, moves 1 and 2 degrade into a wish list. The supplier's velocity has to *include* customer work, otherwise every downstream request competes with the supplier's own roadmap and loses. Budgeting also protects the supplier — it caps how much of their capacity a customer can claim, so the relationship doesn't slide into the veto-power failure mode.

Upstream (Sales) feeds downstream (Shipping); Shipping's needs are negotiated into Sales's backlog, and the contract is nailed down as tests the *upstream* runs — so Sales cannot break Shipping without noticing.

```ts
// sales/acceptance/shipping-contract.test.ts — written *with* the Shipping team,
// runs in *Sales's* CI. Shipping is the customer; this is the order they placed.
test('a submitted order exposes a shipping address and line quantities', () => {
  const order = submittedOrderFixture();
  const view = toShippingView(order);
  expect(view.shippingAddress).toBeDefined();
  expect(view.lines.every(l => l.quantity > 0)).toBe(true);
});
```

**Preconditions — when this pattern is actually available to you.** Evans is blunt that the customer role only works if the supplier has a reason to listen: the two teams share management (so they ultimately share goals), or the customer genuinely *is* a paying customer. A downstream team that "plays customer" to a vendor, an open-source maintainer, or a department with its own KPIs is not in a Customer/Supplier relationship no matter what the Context Map says — it is a **Conformist** that hasn't admitted it yet, and should either accept that or build an **Anticorruption Layer**.

Other ways it degrades:

- **Too many customers.** If five downstream teams each negotiate their own requirements into one upstream's plan, the upstream drowns in bespoke asks. That's the cue to switch to **Open Host Service + Published Language**: one protocol for everyone, one-off translators for the outliers.
- **The tests aren't in upstream CI.** If the acceptance tests live downstream, the upstream team still only learns about breakage after the fact. The location of the tests is the whole point.
- **The customer skips planning.** Then requests arrive mid-iteration, unbudgeted, and the upstream team is back to choosing between "break our plan" and "let them wait".

→ **Beck:** the acceptance tests are *communication* in the most literal sense — the downstream team writing down, in executable form, what they mean by "the interface". **Ousterhout §8, *Designing for Change*:** the interface is defined from the *consumer's* side (what Shipping needs from an order), not by exposing whatever Sales happens to have — which is what keeps it narrow. The modern name for move 4 is *consumer-driven contract testing*; Evans described it in 2003.

#### Conformist

When the upstream team has no motivation to accommodate you (a vendor, a distant department), and their model is *good enough*:

> Eliminate the complexity of translation between BOUNDED CONTEXTS by slavishly adhering to the model of the upstream team.

You adopt their model as your own — their types, their names, their quirks — and pay nothing for translation. It only works if their model is tolerable to build on; and you accept that when they change, you change.

```ts
// payment/ — Conformist to the payment provider.
// We use the provider's SDK types directly as our model; no translation layer.
import { PaymentIntent, PaymentIntentStatus } from '@provider/sdk';

export function isSettled(intent: PaymentIntent): boolean {
  return intent.status === PaymentIntentStatus.Succeeded;
}
```

→ This is a deliberate **tactical** choice in Ousterhout's sense (§3): cheap now, and you've accepted the bill later. Legitimate when the domain is peripheral — it becomes a mistake the moment the upstream model starts distorting *your* core concepts.

#### Anticorruption Layer

The opposite choice: the other model is *not* something you want in your code — a legacy system, a badly-designed vendor API, or simply a model that solves a different problem.

> Create an isolating layer to provide clients with functionality in terms of their own domain model. The layer talks to the other system through its existing interface, requiring little or no modification to the other system. Internally, the layer translates in both directions as necessary between the two models.

Evans builds it from three familiar pieces: a **Facade** (simplifies the other system's interface), an **Adapter** (converts its protocol/calls to yours), and **Translators** (convert the *objects*). The domain side sees only its own concepts:

```ts
// legacy-erp/ — the other model, as it actually is. We don't get to change this.
interface ErpCustRec {
  CUST_NO: string;
  CR_LIM: number;        // cents, as a plain number
  BAL_OUT: number;       // cents
  STAT_CD: 'A' | 'H' | 'C'; // active / on hold / closed
}

// sales/infrastructure/erp/ErpCustomerTranslator.ts — ANTICORRUPTION LAYER
// Translator: their record → our Aggregate. All the ugliness is contained here.
class ErpCustomerTranslator {
  toDomain(rec: ErpCustRec): Customer {
    if (rec.STAT_CD === 'C') {
      throw new Error(`Closed ERP account ${rec.CUST_NO} cannot be a Sales Customer.`);
    }
    return Customer.reconstitute(
      new CustomerId(rec.CUST_NO),
      Money.fromCents(rec.CR_LIM, 'EUR'),
      Money.fromCents(rec.BAL_OUT, 'EUR'),
    );
  }
}

// Adapter + Facade, exposed to the domain as an ordinary Repository (§5)
export class ErpCustomerRepository implements ICustomerRepository {
  constructor(
    private readonly erp: ErpClient,                 // their protocol
    private readonly translate: ErpCustomerTranslator
  ) {}

  async findById(id: CustomerId): Promise<Customer | null> {
    const rec = await this.erp.fetchCustRec(id.value); // their call, their shape
    return rec ? this.translate.toDomain(rec) : null;   // our model comes out
  }
}
```

The Sales domain now imports `ICustomerRepository`, never `ErpCustRec`. If the ERP is replaced, only the layer changes. The cost is the layer itself — worth paying exactly when the foreign model would otherwise *corrupt* yours.

→ The most direct three-way correlation in this chapter:
- **Beck, *Isolate Technical Details*:** the ACL is that principle aimed at a *foreign model* instead of a framework.
- **Ousterhout §8, *Designing for Change* (DIP):** the domain depends on its own interface; the layer implements it. And an ACL is a textbook **deep module (§5)**: a tiny interface (`findById`) hiding a large, unpleasant implementation.
- **Ousterhout §1.1, *information leakage*:** letting `STAT_CD: 'A' | 'H' | 'C'` reach the domain is leakage of *someone else's* design decisions into yours.

#### Separate Ways

> Declare a BOUNDED CONTEXT to have no connection to the others at all, allowing developers to find simple, specialized solutions within this small scope.

Integration is always expensive. If two contexts don't really need each other — the overlap is small and a user can live with two screens instead of one — the cheapest relationship is *none*. The models can then each be as simple as their own problem allows.

→ Evans's version of Beck's and Ousterhout's shared warning against speculative generality: don't build the bridge until you need to cross it.

#### Open Host Service and Published Language

When *many* contexts need to integrate with one subsystem, writing a bespoke translator for each is unsustainable. Instead the subsystem publishes one well-defined protocol:

> Define a protocol that gives access to your subsystem as a set of SERVICES. Open the protocol so that all who need to integrate with you can use it. Enhance and expand the protocol to handle new integration requirements, except when a single team has idiosyncratic needs. Then, use a one-off translator to augment the protocol for that special case so that the shared protocol can stay simple and coherent.

The protocol needs a language to speak — a **Published Language**: a documented, shared interchange model (a schema) that both sides translate into and out of, rather than exposing anyone's internal domain model directly.

> Use a well-documented shared language that can express the necessary domain information as a common medium of communication, translating as necessary into and out of that language.

```ts
// shipping/published/v1.ts — PUBLISHED LANGUAGE (versioned, documented, stable)
// Not our internal Shipment Aggregate: a deliberately flat interchange model.
export interface ShipmentRequestV1 {
  schemaVersion: 1;
  orderRef: string;
  recipient: { name: string; addressLines: string[]; countryCode: string };
  parcels: { sku: string; quantity: number; weightGrams: number }[];
}

export interface ShipmentAcceptedV1 {
  schemaVersion: 1;
  shipmentRef: string;
  estimatedDelivery: string; // ISO-8601 date
}

// shipping/api/ShippingService.ts — OPEN HOST SERVICE
// One protocol for every consumer (Sales, Returns, the web shop, partners).
export interface ShippingService {
  requestShipment(request: ShipmentRequestV1): Promise<ShipmentAcceptedV1>;
}

// Inside: translate from the published language into our real model, and back.
export class ShippingServiceImpl implements ShippingService {
  async requestShipment(req: ShipmentRequestV1): Promise<ShipmentAcceptedV1> {
    const shipment = ShipmentFactory.fromRequest(req);   // published → domain
    await this.shipments.save(shipment);
    return { schemaVersion: 1, shipmentRef: shipment.id.value, estimatedDelivery: shipment.eta.toISOString() };
  }
}
```

Consumers *conform* to the published language (cheap, because it was designed to be conformed to) instead of each building an anticorruption layer against Shipping's internals. Shipping, in turn, can refactor its Aggregates freely as long as `v1` still holds.

→ **Ousterhout §6, *Designing for Obviousness*** and **Beck, *Code Communicates Intent***: a Published Language is a shared vocabulary made *formal* — the Ubiquitous Language (§2) pinned down into a schema at the point where two teams must agree without talking every day. And the *"one-off translator for idiosyncratic needs"* rule is Ousterhout's general-purpose-vs-special-purpose advice: keep the common interface small and general; push the special cases to the edge.

### Choosing a strategy

A few rules of thumb Evans gives for picking among these:

1. **Decide as a team.** The context boundaries and the relationship patterns are decisions for the whole team (or teams), made explicit on the Context Map — not something one developer discovers in a pull request.
2. **Put yourself in context.** Know which Bounded Context *you* are working in; most modeling confusion comes from unknowingly straddling two.
3. **Match the pattern to your real leverage.** You can only be a *Customer* if the supplier will listen. If they won't, you're choosing between *Conformist* and an *Anticorruption Layer*. If you don't need them at all, go *Separate Ways*.
4. **Sharing costs coordination.** The more you share (Shared Kernel → single context), the more you pay in communication overhead. Merging two contexts is a real option, but only when both teams gain from the unified model and can afford to work as one.
5. **Protect the core.** Where the foreign model would distort concepts central to *your* domain, translate (ACL). Where it's peripheral, conform.

→ **Ousterhout §3, *Strategic vs. Tactical Programming*, at organizational scale:** Conformist and Separate Ways are tactical — fast, low-investment, fine at the periphery. Anticorruption Layers, Open Host Services and a maintained Context Map are strategic investments in keeping the *core* model clean. Evans's contribution over both other books is to say plainly that the right answer depends on **who controls what**, not just on the code.

---

## 7. Worked Example — Importing Patient Files from HIS EDI Messages

A case from our own domain to test the strategic patterns against. Dutch GP practices run a **HIS** (huisartsinformatiesysteem). When a patient's file has to leave the HIS — to another practice, or into a system like ours — the HIS exports it as an **EDI** message: an EDIFACT-based text format (e.g. the MEDOVD record-transfer message) built from segments like `UNH`, `PNA`, `DTM`, `FTX`, each with positional, code-qualified elements. We have to read those files and make the contents usable in our application.

```
UNA:+.? '
UNH+1+MEDOVD:D:96A:UN'
PNA+PAT+123456782:BSN+Jansen:J.'
DTM+329:19750412:102'                 ← 329 = birth date, 102 = CCYYMMDD
...
FTX+SOE+++S:Hoofdpijn sinds 3 dagen'  ← free text carrying a SOEP line
```

*(Illustrative shape, not a faithful MEDOVD — the point is the structure: segment tag, then qualifier codes, then values, with the meaning of a value depending on the qualifier next to it.)*

Two designs are on the table:

- **A. Use the library's output directly.** An EDI parsing library (or a vendor SDK) hands us segments, or a typed message object. Our application code, screens and rules work on that structure as-is.
- **B. Add our own layers.** The library parses the *syntax*; a translation layer builds *our* domain objects (`Patient`, `Episode`, `JournalEntry`, `Prescription`, `Measurement`); nothing outside the import module ever sees an EDI type.

Before weighing them, do what Chapter 14 says to do first: **draw the Context Map, honestly.** There are more than two models here.

```
  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐
  │   HIS "A"    │  │   HIS "B"    │  │   HIS "C"    │   each vendor's own internal
  │  (external)  │  │  (external)  │  │  (external)  │   model; we have no leverage
  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘
         └────────────┬────┴────────────┬────┘
                      ▼   each HIS *conforms* (imperfectly) to
             ┌────────────────┐
             │  EDI standard  │   PUBLISHED LANGUAGE — owned by a standards body,
             │  (MEDOVD etc.) │   nobody's internal model
             └───────┬────────┘
                     ▼   the library author's reading of the standard
             ┌────────────────┐
             │  Parsing lib   │   upstream to us; open source → Conformist,
             └───────┬────────┘   not Customer/Supplier
                     ▼   ◀── the choice: Conformist (A) or Anticorruption Layer (B)
             ┌────────────────┐
             │  Import ctx    │   ours
             └───────┬────────┘
                     ▼   Customer/Supplier — Core is the customer
             ┌────────────────┐
             │  Core domain   │   ours: patient dossier, portal, e-consult
             └────────────────┘
```

Three things the map makes visible that the "library vs. own layers" framing hides:

1. **The standard is a Published Language, but each HIS speaks a dialect.** In practice the vendors fill the same segments differently: coded vs. free text, which qualifier they use for an episode's start date, how SOEP lines are packed into `FTX`. Conforming to the *standard* does not make you compatible with the *HISes*.
2. **The library is one more model between us and the standard.** Its types are the author's interpretation — what they chose to type strongly, what they left as `string[][]`, how they name things. We don't get a vote (Conformist), and it can change under us with a major version.
3. **The only relationship where we hold real leverage is internal**: Import → Core. That is exactly where Customer/Supplier belongs — see below.

### Option A — Conformist to the library

```ts
// What the library gives us (illustrative). This is *their* model of EDIFACT syntax.
interface EdiSegment { tag: string; elements: string[][] }        // 'DTM', [['329','19750412','102']]
interface EdiMessage { type: string; version: string; segments: EdiSegment[] }

// Application / UI code working straight on the library's output.
function patientBirthDate(msg: EdiMessage): Date | undefined {
  const dtm = msg.segments.find(s => s.tag === 'DTM' && s.elements[0][0] === '329');
  return dtm ? parseEdiDate(dtm.elements[0][1], dtm.elements[0][2]) : undefined;
}
```

| Pro | Con |
| :--- | :--- |
| **Fast to start.** No model to design; the parser's output *is* the data structure. | **The meaning lives in magic codes, everywhere.** `'329'` means "birth date" — but only in the head of whoever wrote this line. The next screen that needs a birth date repeats it. Same smell as the inline `* 1.1` in §1. |
| **No translation layer to maintain.** One fewer place for bugs. | **Their model becomes our Ubiquitous Language.** Domain experts talk about *episodes* and *contacts*; the code talks about `FTX` segments with qualifier `SOE`. §2's feedback loop between experts and code is broken. |
| **Nothing to keep in sync** when the standard is exactly what we want to show. | **Every dialect leaks into every consumer.** HIS B packs SOEP lines differently → every place that reads journal text needs an `if (his === 'B')`. |
| **Legitimate for a throwaway** migration script, a prototype, or a single-HIS proof of concept. | **Library changes ripple through the whole app.** A v3 that renames `elements` or types segments differently touches every screen, not one module. |
| | **No place for our rules.** "A measurement must have a unit"; "an episode without ICPC code is flagged, not dropped" — with no domain object there is nowhere to *put* these except inline. |

Evans's verdict on Conformist applies verbatim: legitimate *"when the upstream model is good enough"* and the area is *peripheral*. The syntax of EDIFACT is peripheral to us. The meaning of a patient's medical history is not — it's our core. Option A applies a peripheral-grade strategy to a core-grade problem.

### Option B — Anticorruption Layer, our own model

```ts
// import/domain/ — OUR model. No EDI types anywhere in here.
export class Patient { /* Aggregate Root: identity (BSN), name, birth date, ... */ }
export class Episode {   /* Aggregate Root: title, ICPC code, open/closed, journal entries */ }
export class JournalEntry { /* Value Object: date, SOEP part, text, author */ }
export class ImportedPatientFile {
  constructor(
    readonly patient: Patient,
    readonly episodes: ReadonlyArray<Episode>,
    readonly warnings: ReadonlyArray<ImportWarning>   // what we could *not* map, and why
  ) {}
}

// import/infrastructure/edi/EdiPatientFileTranslator.ts — ANTICORRUPTION LAYER
// Translator (their objects → ours). All EDI knowledge stops here.
export class EdiPatientFileTranslator {
  constructor(private readonly dialect: HisDialect) {}

  toDomain(msg: EdiMessage): Result<ImportedPatientFile, ImportError> {
    const warnings: ImportWarning[] = [];
    const patient = this.patient(msg, warnings);
    if (!patient.ok) return err(patient.error);      // no identity → nothing to import

    const episodes = this.dialect
      .episodeGroups(msg)                             // *where* an episode starts differs per HIS
      .map(group => this.episode(group, warnings));

    return ok(new ImportedPatientFile(patient.value, episodes, warnings));
  }

  private patient(msg: EdiMessage, warnings: ImportWarning[]): Result<Patient, ImportError> {
    const birth = EdiDate.from(findDtm(msg, DtmQualifier.BirthDate));   // '329' lives here, once, named
    // ...
    return ok(Patient.reconstitute(/* ... */));       // reconstitution, not creation — see §5
  }
}

// One implementation per HIS. The *standard* says what a segment is;
// the *dialect* says what this vendor actually does with it.
export interface HisDialect {
  episodeGroups(msg: EdiMessage): EdiSegment[][];
  soepLines(ftx: EdiSegment): SoepLine[];
}
```

| Pro | Con |
| :--- | :--- |
| **The domain speaks the Ubiquitous Language.** `Episode`, `JournalEntry`, `Prescription` — the terms a huisarts uses. Experts can read the model and spot what's wrong. | **A layer to design and maintain.** Every field we care about is mapped twice (their shape → ours). Real up-front cost. |
| **EDI knowledge is in one place.** Qualifier codes, date formats, dialect quirks: all behind the translator. The rest of the app doesn't know EDI exists. | **Risk of a "shadow standard".** If we mirror the EDI structure one-to-one in our classes, we've paid for a layer and got Option A in disguise. The model must be *ours*, shaped by what the Core needs. |
| **Dialects are an explicit concept.** `HisDialect` is a Strategy; adding HIS D is a new class, not a grep for `if (his ===`. | **Translation loses information** by design. Anything we don't model, we drop — so the layer must *say* what it dropped (`ImportWarning`), or we're silently changing data (§3). |
| **Library and standard changes are contained.** A library v3 or a new message release touches the translator and nothing downstream of it. | **A second model means a second place to get it wrong.** A translator bug corrupts every import silently unless we test against real exports. |
| **Somewhere for our rules to live.** Import policies, invariants and flags are domain objects, testable without an EDI file in sight. | **Tempting to over-model early.** We should model what the Core *uses*, and let the rest stay as raw text or warnings until someone needs it. |

### Where the complexity actually lives

The framing "library vs. layers" makes it sound like one decision. It's two, because the complexity sits in two very different places:

| Layer of the problem | What's hard | Nature | Verdict |
| :--- | :--- | :--- | :--- |
| **Syntax** | Segment splitting, the `?` release character, character sets (UNOA/UNOC, Latin-1), repeating groups, message release versions (`D:96A`). | Generic, well specified, no domain knowledge. Every EDI user in the world has the same problem. | **Conform.** This is what a library is for. Writing our own tokenizer is speculative generality. |
| **Semantics** | Which qualifier means what; ICPC codes for episodes; ATC / G-standaard for medication; NHG lab codes; partial dates (year only); SOEP lines hidden in `FTX` free text; each HIS's dialect. | *Our* domain. Wrong here means a wrong medical history. | **Translate.** This is where the model earns its keep. |

So the recommended shape is not A *or* B but **A at the syntax layer, B at the semantic layer** — which is precisely Evans's rule 5 in *Choosing a strategy*: *conform where peripheral, protect the core.*

The specific complexities, and the chapter that has already thought about each:

1. **False cognates across HISes (§6, Bounded Context).** *Episode* in HIS A is problem-oriented: an ICPC code, an open/closed state. In HIS B it's closer to a grouping of contacts. *Contact*, *consult*, *deelcontact* overlap differently per vendor. With Option A the library's (i.e. the standard's) notion of "episode" silently becomes ours, whether or not it matches what our Core means by it. With Option B we *define* what an `Episode` is in our context and make each dialect map to it — and record on the Context Map that "HIS B episode ≠ our Episode".

2. **An import is reconstitution, not creation (§5, Factories).** Our Core may have rules for *new* data — a measurement date can't be in the future, a prescription needs a prescriber. Twenty years of legacy records will violate some of them. Evans is explicit: *"a FACTORY reconstituting an object will handle violation of an invariant differently."* The translator should call `Patient.reconstitute(...)`, not `Patient.register(...)`, and be *flexible* on business-action rules while still refusing to produce a structurally invalid object (an `Episode` with no title *and* no code gets a placeholder plus a warning; a `Patient` with no identity is a hard error).

3. **What is one Aggregate here? (§5, Aggregates.)** The tempting answer — "the whole patient file" — is thousands of journal lines behind one root, saved in one transaction. Too big. The map above already hints at the split: `Patient` and `Episode` as separate roots, `JournalEntry` as a Value Object inside `Episode`. The import itself is then a **unit of work at the Application layer** (§4) that saves several Aggregates, and the question *"if line 3,412 fails, do we reject the file or import the rest with a warning?"* is a domain decision. Give it a name — `ImportPolicy` — exactly like `OverbookingPolicy` in §1, so a domain expert can argue about it.

4. **Don't quietly change data (§3).** An unparseable journal line, a date we can't interpret, a medication code not in our table: the Conformist approach tends to render `undefined` and move on. Evans: *"Quietly changing data is completely unacceptable in most applications"* — and in a medical file it's dangerous. Every drop must surface as an `ImportWarning` the practice can see. This is the throw-vs-`Result` rule: malformed input is an *expected* boundary failure, so the translator returns a `Result` with warnings; it neither crashes nor pretends.

5. **Change from three directions (§6, ACL).** The library ships a breaking version; the standard publishes a new release; a HIS vendor changes how it fills `FTX` in a Tuesday update. Under Option A each of these is a cross-cutting change. Under Option B the first two hit the translator, the third hits one `HisDialect`. The layer is the price; this is what it buys.

6. **Shared mapping tables (§6, Shared Kernel).** ICPC, ATC and NHG code tables are needed by Import *and* by Core. They are a natural — and small — Shared Kernel: a handful of Value Objects (`IcpcCode`, `AtcCode`) both contexts mean the same thing by. Keep it to the codes; don't let `Episode` itself drift into the kernel or the two contexts collapse into one.

### Customer/Supplier — where we *do* have leverage

We cannot be a Customer to a HIS vendor or to an open-source parser; toward them we are Conformist-with-an-ACL, and the substitute for "acceptance tests in the upstream's CI" is **regression fixtures from real (anonymised) exports per HIS running in *our* CI**. If the supplier won't run our tests, we run their output through ours.

But between our own **Import** and **Core** contexts, the pattern applies in full — and it answers the question *"what should the import model contain?"*:

- **Core plays the customer.** In Import's planning, the Core team brings what it needs from an imported file, ranked: "episodes with ICPC codes", "active medication with ATC", "measurements with units", and only later "free-text correspondence". That ranking *is* the scope of the import model — the guard against over-modelling in Option B's con column.
- **Negotiate and budget.** "Support HIS C's medication format" is estimated and given a slot in Import's iteration, with a date Core can plan around. Import's own roadmap (a new library version, performance) is budgeted alongside it.
- **Acceptance tests as the contract, in Import's CI:**

```ts
// import/acceptance/core-contract.test.ts — written *with* the Core team, runs in *Import's* CI.
// Core is the customer; these are the properties Core relies on.
describe('imported patient file', () => {
  test('every episode has an ICPC code or an explicit "uncoded" marker', () => {
    const file = importFixture('his-b/patient-0042.edi');
    expect(file.episodes.every(e => e.icpc !== undefined || e.isUncoded)).toBe(true);
  });

  test('nothing is dropped silently: skipped lines appear as warnings', () => {
    const file = importFixture('his-a/malformed-journal-line.edi');
    expect(file.warnings).toContainEqual(expect.objectContaining({ kind: 'UNPARSEABLE_JOURNAL_LINE' }));
  });
});
```

Import can now rewrite the translator, swap the parsing library, or add a dialect without fear: if these pass, Core is fine. And Core has a place — planning, not a Slack thread — to ask for more.

### How the book helps, in one table

| Complexity we hit | Pattern / chapter | What it tells us to do |
| :--- | :--- | :--- |
| "Library or own model?" feels like one decision | Context Map (§6) | Draw all the models first: HIS dialects, standard, library, Import, Core. It's several relationships, not one. |
| Same word, different meaning per HIS | Bounded Context, false cognates (§6) | Define *our* `Episode`; map each dialect to it; write the mismatch down. |
| Where to conform, where to translate | Conformist vs. ACL; *protect the core* (§6) | Conform on syntax (peripheral), translate on semantics (core). |
| Old records break "new data" rules | Factory reconstitution (§5) | Import via `reconstitute`, lenient on business-action rules, strict on structure. |
| One transaction for a whole file? | Aggregate boundary (§5), Application layer (§4) | Several roots; the import is a unit of work; name the reject-or-warn rule as an `ImportPolicy`. |
| Unmappable data | Don't quietly change data (§3); throw-vs-`Result` | Return a `Result` with `ImportWarning`s; never render `undefined` and move on. |
| ICPC / ATC tables needed on both sides | Shared Kernel (§6) | Share the code Value Objects, and nothing else. |
| What should the import model contain? | Customer/Supplier (§6) | Core ranks its needs in Import's planning; that ranking is the model's scope. |
| How does Import change safely? | Customer/Supplier acceptance tests; Continuous Integration (§6) | Core's expectations as tests in Import's CI; per-HIS fixtures as the stand-in for tests we can't put in the vendor's CI. |

→ **Ousterhout:** the translator is a *deep module* (§5) — `toDomain(msg)` is a one-method interface over all of EDIFACT's ugliness — and `HisDialect` is *designing for change* (§8). Option A is *tactical programming* (§3): fast now, and every screen pays interest later. **Beck:** `DtmQualifier.BirthDate` over `'329'` is *Names Reveal Purpose*; the acceptance tests are *communication* between two teams made executable.

---

## Correlations at a Glance

| Evans — *Domain-Driven Design* (Ch 1–4, 6, 14) | Beck — *Implementation Patterns* | Ousterhout — *A Philosophy of Software Design* |
| :--- | :--- | :--- |
| Ubiquitous Language | Names Reveal Purpose; Code Communicates Intent | §6 Designing for Obviousness |
| Knowledge-rich model (behavior + rules) | Hide Data, Expose Behavior; Classes Protect Invariants; Value Objects | §5 Information Hiding |
| Communicating intent via Policy objects | Expressive Conditionals | §3 Strategic Programming (Strategy pattern) |
| Knowledge crunching / distillation | The three values reinforce each other | §4 Continuous Refinement ("continuous conversation") |
| Model-Driven Design (code expresses the model) | Code is communication | §6 Code communicates intent |
| Don't fake a model in the UI | Classes Protect Invariants; throw-vs-`Result` | §1.1 Information leakage; §6 illegal states unrepresentable |
| Isolating the Domain (layers) | Isolate Technical Details | §8 Designing for Change (DIP) |
| Smart UI anti-pattern | Avoid procedural code in disguise | §2 Shallow modules; §3 tactical programming |
| Aggregate (root + invariants + transaction boundary) | Classes Protect Invariants; Hide Data, Expose Behavior | §5 Information Hiding (deep module); §1.1 no leakage of internals; §6 illegal states unrepresentable |
| Factory (atomic creation; reconstitution differs) | Complete Constructor; Factory Method | §3 Strategic Programming |
| Repository (collection illusion over Aggregate Roots) | Isolate Technical Details | §8 Designing for Change (DIP); §5 deep module over persistence |
| Bounded Context (one model, one meaning per term) | Names Reveal Purpose (relative to a context) | §5 Information Hiding at subsystem scale; §1.1 leakage between contexts |
| Continuous Integration (code *and* concepts) | The three values reinforce each other | §4 Continuous Refinement |
| Shared Kernel (keep it small) | — | §2 Wide, shallow interfaces are coupling points |
| Customer/Supplier (customer in planning; budgeted; acceptance tests run upstream) | Tests as communication | §8 Interface defined from the consumer's side |
| Conformist / Separate Ways | Don't build for hypothetical futures | §3 Tactical choice, legitimate at the periphery |
| Anticorruption Layer (Facade + Adapter + Translator) | Isolate Technical Details | §8 DIP; §5 deep module; §1.1 leakage of someone else's design |
| Open Host Service + Published Language | Code Communicates Intent | §6 Obviousness; general-purpose interface, special cases at the edge |
| EDI import: conform on syntax, translate on semantics (§7) | Names Reveal Purpose (`DtmQualifier.BirthDate` over `'329'`) | §3 Tactical (Option A) vs. strategic (Option B); §5 translator as deep module; §8 `HisDialect` |

### The One-Line Synthesis

All three books argue the same thing from different entry points:

- **Beck:** write code that *communicates* — to humans, in their language.
- **Ousterhout:** hide complexity behind *deep modules* so the system stays comprehensible.
- **Evans:** the thing the code should communicate, and the thing worth hiding complexity *for*, is a **shared model of the domain.**

Beck and Ousterhout tell you *how* to build a clear, deep module. Evans tells you *what it should be a module of* — and insists the answer is discovered in continuous conversation with the people who understand the problem.
