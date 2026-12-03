# Related work

Background for [plan.md](plan.md). Project numbers and the tags in brackets refer to that document.

**Verified robot software in proof assistants**

- [ROSCoq](https://rpal.cs.cornell.edu/docs/AnaKne_ITP_2015.pdf) (Cornell, 2015). Robot programs written and proved in Coq, running on an iRobot Create through ROS. The closest ancestor of ROSlean. It needed proof experts throughout and stopped around 2017; our bet is that agents remove that bottleneck.
- [VeriPhy](https://logic.kastel.kit.edu/ap/pub/VeriPhy.pdf) and KeYmaera X (CMU, 2018). A proved model of the physics and the controller is turned into a verified executable plus a runtime monitor that checks whether the real world still matches the model. The best existing answer to our "physical assumptions" question, and a candidate formalism for end-to-end properties.
- [LeanSafeHRC](https://arxiv.org/abs/2611.37697) (November 2026). A safety monitor for human-robot collaboration that is both executed and proved in Lean 4. It shows others are starting to use Lean for robotics; it is a single monitor, with no claim about who writes the specification.

**Specification languages and monitoring for robots**

- [NASA FRET, Ogma and Copilot](https://arxiv.org/abs/2209.14030). Requirements in structured English become runtime monitors for ROS 2. Close to our "specifications for people" idea, but the monitors only observe the robot's software; they do not prove it correct.
- [RoboStar / RoboChart](https://link.springer.com/article/10.1007/s10270-018-00710-z) (York). State-machine notations for robot design with model checking. A mature example of a robotics DSL with formal meaning, and a reference for project 2. Its users are trained modellers.
- Surveys of the field ([Luckcuck et al., 2019](https://arxiv.org/abs/1807.00048); [2025 update](https://arxiv.org/abs/2509.20488)) find that formal methods for robots remain mostly academic, held back by the expertise they demand. That is the [USABLE] risk, and the reason to test it early.

**High-assurance embedded systems**

- [DARPA HACMS](https://trustworthy.systems/projects/TS/SMACCM) (2012–2017). A quadcopter with a verified kernel (seL4) and flight software written in a safe DSL withstood a professional attack team. It proves that end-to-end assurance on a real vehicle is possible, at the cost of several expert teams over years. Relevant to project 7.
- [From Rocq to Metal](https://arxiv.org/abs/2606.02651) (Ledger, 2026). Proved logic running on a small microcontroller, argued explicitly as a way to trust AI-written firmware. A model for projects 1 and 7. For Lean there is so far only a [proof of concept on an ESP32](https://github.com/kuruczgy/lean-esp32), so running Lean on a robot's microcontroller is an open engineering question.

**Agents writing verified code**

- [The vericoding benchmark](https://arxiv.org/abs/2509.22908) (BAIF, 2025). Off-the-shelf models solved 27% of the Lean tasks, against 82% in Dafny. The [FEASIBLE] risk is real for Lean, and this program gives that line of work a demanding applied domain.
- Natural language to formal robot specifications, e.g. [NL2TL](https://arxiv.org/abs/2305.07766). Language models translate English instructions into temporal logic. Relevant to project 5; these works produce the formula and leave open whether it is what the person meant.

**People reading and writing specifications**

- [Little Tricky Logic](https://arxiv.org/abs/2211.01677) (Brown, 2023). A study of how people misread and miswrite temporal-logic formulas; even trained users make systematic errors. Direct evidence on the [USABLE] risk, with public test materials we can reuse for the course (project 3) and the playground (project 4).

**What is new here.** Each ingredient exists separately. No existing project combines them with the human kept only at the specification, and none measures whether non-experts can do that job.