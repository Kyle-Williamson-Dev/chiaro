# Chiaro

Chiaro is a curated, members-only platform where models and photographers book boudoir and fine art nude sessions. Trust and professionalism are the product, not the directory. Every rule below exists to make the platform feel safer and more serious than Model Mayhem.

I'm Kyle, a photographer, and I'm not a professional developer. I'm building this with Claude to learn as I go.

## How to work with me

- Go one step at a time. Before changing anything, tell me which files you'll create or edit and why.
- Explain things in plain language. If you use a Rails term I might not know (enum, callback, scope, policy), say what it means in a sentence.
- Read a file before you edit it. Never guess method, variable, or column names. Most past bugs came from code written against guessed names.
- When creating a new file, tell me the command or generator you used (e.g. `rails g model ...`, `rails g migration ...`) so I learn the workflow.
- Run `bundle exec rspec` after every change and before saying anything is done. The suite must stay fully green.
- Add a request spec for every new feature or page. Specs only protect pages they actually load.
- Don't commit or push unless I ask. When I ask, suggest a one-line commit message.
- If a request would break one of the product rules below, stop and ask me first instead of "fixing" it.
- Don't add anything that costs money (paid services, gems with paid tiers, external APIs) without asking.
- At the end of a session, if I ask, write a devlog entry for `DEVLOG.md` covering decisions, features, bugs (as an Issue / Cause / Fix table), and lessons. Leave out small side questions.

## Stack

- Ruby 4.0.6 (rbenv only; `.ruby-version` is committed), Rails 8, PostgreSQL
- Devise (auth), Pundit (authorization), AASM (state machines), Active Storage + image_processing (libvips), Stimulus, Propshaft
- Solid Queue for background jobs (runs inside Puma: `SOLID_QUEUE_IN_PUMA=true`)
- RSpec with `Devise::Test::IntegrationHelpers` for request specs
- Styling is plain CSS, not Tailwind, on app pages: `chiaro.css` (shared tokens and components) plus one file per layout (`auth.css`, `landing.css`). Each layout loads only `"chiaro"` plus its own file, never `stylesheet_link_tag :app`.
- Look: "chiaroscuro". Near-black, ivory, brass accent; Bodoni Moda headings over Schibsted Grotesk.
- Hosted on Railway (prototype). Every push to `main` redeploys. Project lives in WSL at `~/chiaro`.

## Product rules (don't change without asking me)

**Access**
- Curated: every sign-up is an application. Accounts start `pending` and can't sign in until an admin approves them. `approval_status` is never permitted from a form. An applicant can't be approved without the 18+ record (`age_confirmed_at`).
- Nothing in the app is public except the landing page. Every other page requires sign-in.
- The admin role can't be chosen at sign-up; promotion to admin is console-only.
- Members see each other by display name, never by email.

**Connections and booking**
- Members connect first (like LinkedIn), and only a model and a photographer can connect. Booking requires an accepted connection and starts from the other member's profile.
- A photographer must tick the boundaries pledge to connect with a model, whichever side asked.
- No TFP. Every booked shoot is paid; casting calls require a rate, and the rate is copied onto the booking.
- Either party can cancel a booking while it's `requested` or `confirmed`, with a reason (`changed_plans`, `no_response`, `no_show`, `other`). Once it reaches `feedback_pending`, it can't be cancelled. Unanswered requests auto-expire after 7 days.

**Feedback and credits (the core of Chiaro)**
- After every session, both people must leave feedback and credit each other. Owing feedback blocks new bookings, workshop reservations, and casting applications.
- Feedback stays hidden until both sides have posted. After that, only the two people (and admins) can see it. Feedback is never public on profiles. Profiles show credits and endorsements only.
- A safety report replaces the feedback that person would otherwise owe.
- Endorsement chips only show on a profile once two different people have picked them, and only from credited sessions.
- `credited_bookings` counts one-on-one bookings only. Hosting a workshop needs 3 of those; workshop credits don't count.

**Boundaries**
- 28-item checklist (Yes / Ask first / No). Anything unanswered counts as No.
- A booking whose shoot plan has anything outside the model's limits can't be confirmed. On confirm, the plan and her answers are locked onto the booking (`agreed_boundaries`).

**Privacy**
- Exact addresses and booking locations are visible only to the people involved (and admins).
- Models choose up to 6 preview photos. Unconnected photographers see only those. Gated photos always go through `PortfolioPhotosController` (policy check, then a 5-minute expiring link). Never use Rails' default permanent image URLs for them.
- Safety buddy details are shown only to the member who added them. The buddy link expires after the shoot, and an hourly job deletes the buddy's info.
- Photo delivery has no public record. The model privately answers "Did you get your photos on time?"

**Workshops and calls**
- Only approved models with 3 credited one-on-one bookings can host workshops. Only approved photographers can reserve. Capacity is capped at 20.
- Casting and concept calls can be posted by either role; only the opposite role can apply.

**Business**
- Planned revenue: a photographer booking fee on shoots (part returned as commission) and 15% of workshop bookings. Not built yet. The payment processor is chosen last, before launch.
- The landing page never mentions payments, fees, or the platform cut. Those go in an FAQ.

## Code conventions and gotchas

- Any `references` column named for a role (`host`, `model`, `photographer`, `author`, `requester`, `cancelled_by`) needs `foreign_key: { to_table: :users }` in the migration and `class_name: "User"` on the association.
- The role enum uses `suffix: true`: use `model_role?`, `photographer_role?`, `admin_role?`, never `model?`.
- Enums are stored as integers. Never renumber existing values. New values take the next unused number.
- Pundit policy methods must go above `private`, or controllers and views can't call them.
- `Feedback` (bookings) and `WorkshopFeedback` (workshop spots) are separate on purpose. Don't merge them, because `Feedback`'s `after_create` advances the booking.
- Times: parse with the booking's or workshop's own zone (`zone.parse(...)`) and assign explicitly. Assigning inside `Time.use_zone` saves UTC.
- When replacing a file, replace the whole file. Two definitions of the same enum or method break every test that loads the file.
- Save a migration's contents before running `db:migrate`. An empty migration still gets marked as run.
- Test setup: users in specs need `approval_status: :approved`, bookings need a `requester:`, and they reach feedback through `confirm!` then `complete!`. Copy setup from existing specs rather than guessing.
- If Rails says a method is undefined that clearly exists, clear the bootsnap cache: `rm -rf tmp/cache/bootsnap`.
- Railway: `config/master.key` is gitignored (Railway uses the `RAILS_MASTER_KEY` variable). Uploads vanish on every deploy until Cloudflare R2 is set up at launch. Logs: `railway logs`; console: `railway ssh` then `bin/rails console`.

## Where things stand

Built: applications and admin approval, profiles, connections and member search, bookings (with schedules, shoot plans, boundary matching, cancellations, auto-expiry), blind feedback and credits, endorsements, safety reports, inbox, safety buddy and chaperone, photo delivery tracking, private portfolios with lightbox, model-hosted workshops with feedback, travel dates ("Coming to town"), casting and concept calls, and the full chiaroscuro styling pass.

Next:
- Click through the whole flow by hand on Railway with two test accounts, and check every new page on a phone
- Polish pass on newer pages: wording, empty states, mobile layouts
- Small gaps: calls can't be edited, member search pagination, portfolio photo reordering
- At launch (all waiting on budget): paid Railway, Cloudflare R2 for photos, a mail service (Postmark or Resend) for notifications, a domain (a variant of "chiaro"), a practice deploy, and payment processor applications last
- Back burner: coaching as a booking type, a strike/suspension system, third-party ID verification
