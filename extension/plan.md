# Specifications for people, code for agents: a Lean robotics research program

## 1. Summary
The program bets that once agents write Lean code and proofs well, the important skill is writing and inspecting specifications. A robot is a good place to study that skill because of its safety consequences (if the control software were to be vibecoded and not vericoded), becuase a mistake in a specification show visually, and because the messiness of the physical world opens interesting challenges for verification.

While emphasizing specifications, we do not want to move away from reality. The goal is to be able to write programs for physical robots. 

The hypothesis is:
A technically inclined person (for simplicity, we'll use the term *programmer*) will be able to understand Lean specifications, and this will allow them to write robot software. The backend takes care of the implementation details (the hardware platform, optimizations, etc.)

### Failure scenarios:

 1. Writing specs turns out to be more difficult or beyond reach for programmers. [USABLE]
 2. Agents cannot write efficient, high-quality software from specs alone. [FEASIBLE]
 3. The problem does not exist, and so everybody is happy writing robotic software the way it is right now. [USEFUL]
 4. The approach works in simulation, but physical robots turn out to be a too messy domain. [REAL]

### Results if the project is successful:

1. Safe **high-level**  programming for robots now opens the space of working with robots to many more engineers than currently possible.
2.  Robots become a useful educational platform for people getting into formal specs. If our hypothesis about the future is correct, people getting into formal specs equals people getting into programming. 
3. At least one serious robotic project has ROSlean in its repositories. 
4. While specification language is open, we identify some common patterns of specifications for common tasks, and this then also includes identifying what formalisms are the most suitable. We are starting with Lean, but potentially we may talk about state machines, such as TLA+ style state machines or Veil-style state machines, or signal temporal logic, or similar. 

**Main goal (spec-only robot programming).** A person (a technically inclined person, not necessarily a roboticist) writes a short specification of what a small robot must and must never do (alternatively: a person describes in language and reviews the specs written by agents). Agents produce the controller and proofs that it satisfies the specification. The person trusts three things only: the specification, a listed set of physical assumptions, and a short, counted list of trusted components. An interesting stretch goal is building verified firmwares.

The program runs three strands under one umbrella of vericoding for robotics:

- Read & Write. A browser course that teaches people to review robot specifications without writing proofs. As a followup: a challenge for humans in which they write specifications and adversarial agents actively try to sabotage safety properties while adhering to the (potentially incomplete or wrong) specification.
- New software stack. A small stack of Lean packages extracted from ROSlean, with a hard line between human-owned specification files and agent-owned code and proofs. A Lean DSL for writing end-to-end robotics software (with emphasis on specs).
- [stretch goal] Hardware. Open-source hardware and verified firmware for end-to-end vericoding for robots.
  
## 2. Small Projects
  
  The research program runs as a sequence of smaller, self-contained projects.  This will allow us to understand better the challenges in the domain, to learn what  roboticists may be excited about, to understand what formalisms may be necessary for the robotics domain, and to iterate quickly on those lessons. Each project is tagged in brackets with the failure scenarios it derisks.

1. [REAL] Bring the existing ROSlean software to hardware. Those should be simple robots, not the full ROS robots (e.g. Arduino Alvik, XRP). The software should be the same: just a different interface for different robot platforms.

2.  [USEFUL, REAL] Based on the lessons from ROSlean, create a domain-specific language for working with Lean robots. Then, create some end-to-end software on those simple robots using that language. This will then open questions of what kind of formalisms we need for the end-to-end properties. Always do it equally on hardware and in the browser simulation. 

3. [USABLE] Create a course on writing specifications for robots

4. [USABLE] Create an adversarial specification playground in a browser. The idea is to get the participants to write their specifications, and our adversarial agent to try to exploit the specification to still do something unsafe. 

5. [USABLE] Create a full pipeline going from a natural language description of what the robot should do, to generation and reviews of specifications, and implementation in the Lean DSL. This should include an adversarial agent, but here as a helper who tries to highlight potentially ambiguous situations. 

6. [FEASIBLE, USEFUL] Implement more ROS packages (choose based on the feedback from the community).

7. [REAL] With help from the Secure Stack team, explore how deep we can go verifying robots. It's about the firmware, and then the hardware, and all the sensors: how we can reduce the trust surface. 

8. [USEFUL, REAL] Create an educational platform focused around vericoding for robots that extends from browser into the hardware platform. Aim at school kids.

9. [USEFUL, FEASIBLE] Find a realistic industrial robotic scenario and re-write their software in Lean as a proof of usefulness and feasibility.

### Timeline
I propose starting with projects 1-4. Each of those projects is designed to be around 2 weeks of effort in its simplest form. After them, we will know whether [REAL] and [USABLE] hold.

Initial derisking of USABLE is a non-project work on spreading the word on current ROSlean result and carefully listening to feedback from community.

### Team
Ideally, a team of two people. I know that Misha has already experience in robotics. Additionally, a collaboration with local universities may be helpful to get early user base.


## 3. What already exists
[ROSlean](https://beneficial-ai-foundation.github.io/ROSlean/) is the starting point. It was built almost entirely by coding agents working from written briefs, and it gives early evidence on three of the four failure scenarios.

**What was built**

1. **Two ROS 2 nodes whose decisions are made by Lean code.** `twist_mux` chooses which velocity command reaches the robot (planner, joystick, emergency stop). The collision monitor, a port of the core of Nav2's, stops or slows the robot when the lidar sees an obstacle. Both read the original configuration files and can replace the original node without changes to the rest of the system.
2. **Machine-checked theorems about those decisions**, with no unproved steps. Examples: an engaged emergency-stop lock blocks every lower-priority source; a stale or missing laser scan produces a stop; the monitor never increases a commanded speed.
3. **An explicit list of what is trusted and not proved**: the thin C++ layer that talks to ROS, the Lean compiler and runtime, and one motion simulation kept in C++. This list is the prototype of the "short, counted list of trusted components" in the main goal.
4. **Evidence that the Lean nodes behave like the originals**: tens of thousands of randomized commands run through both, with every difference documented. In simulation, Nav2 drives a robot through an apartment with the Lean monitor about as well as with its own (a median of 8.5 against 9 places reached per run, over 16 and 17 runs).
5. **A [browser playground](https://beneficial-ai-foundation.github.io/ROSlean/)** in which both nodes run with the same Lean code compiled to WebAssembly, plus tutorials, a demo video and a published container image.

**What it taught us**

- [FEASIBLE] Agents can port a real robotics component to Lean and prove non-trivial properties about it. A decision costs 6 to 9 times the original's, which is still tens of microseconds.
- [USEFUL] Writing the specification shed light interesting aspects in the implementation. We tried to prove "when a stop is needed, a stop command is sent"; it is false, because after a period of zero speed the node goes silent. The proofs also exposed a malformed laser scan that is read as "nothing in the way".
- [USABLE] The hard part was not the proofs but deciding what to state and reading what had been stated. That is the observation this program is built on.

**What it does not show yet**

- Nothing has run on a physical robot; all evidence is from simulation. Project 1 addresses this.
- The specifications were written and reviewed by us. Nobody outside the team has tried.
- No ROS practitioner has adopted it.

## 4. Related work

See [related_work.md](related_work.md). In short: each ingredient of this program exists separately, but no existing project combines them with the human kept only at the specification, and none measures whether non-experts can do that job.
