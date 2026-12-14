use std::collections::HashMap;

use super::grid::GridMirror;

pub mod status {
    pub const FAILURE: i32 = 0;
    pub const SUCCESS: i32 = 1;
    pub const RUNNING: i32 = 2;
}

pub mod node_type {
    pub const SELECTOR: i32 = 1;
    pub const SEQUENCE: i32 = 2;
    pub const PARALLEL: i32 = 3;
    pub const PARALLEL_FAIL_EARLY: i32 = 4;
    pub const ACTION: i32 = 5;
    pub const TIMEOUT: i32 = 6;
    pub const STUCK_SENSOR: i32 = 7;
    pub const RETRY: i32 = 8;
    pub const COOLDOWN: i32 = 9;
    pub const OBSERVER: i32 = 10;
    pub const SERVICE_NATIVE: i32 = 11;
    pub const SERVICE_INTENT: i32 = 12;
    pub const PROGRESS_PASS: i32 = 13;
    pub const TARGET_PERSISTENCE: i32 = 14;
    pub const CONDITION: i32 = 15;
}

pub mod condition {
    pub const HAS_TARGET: i32 = 1;
    pub const FLEEING: i32 = 2;
}

pub mod flag {
    pub const TARGET_LIVE: u32 = 1;
    pub const TARGET_UNTHOUGHT: u32 = 2;
    pub const FLEEING: u32 = 4;
}

pub mod signal {
    pub const TARGET_LOST: i32 = 1;
    pub const LOW_HEALTH: i32 = 2;
    pub const SQUAD_CHANGED: i32 = 3;
    pub const PAIN_CRITICAL: i32 = 4;
    pub const HUNGRY: i32 = 5;
    pub const TARGET_DEATH: i32 = 6;
    pub const BAIT_DEATH: i32 = 7;
    pub const ATTACKED: i32 = 8;
    pub const PATH_BLOCKED: i32 = 9;
}

pub mod monitor {
    pub const HEALTH: i32 = 1;
    pub const PAIN: i32 = 2;
    pub const HUNGER: i32 = 3;
}

pub mod intent {
    pub const ACTION: i32 = 0;
    pub const SERVICE: i32 = 1;
    pub const CLEAR_PATH: i32 = 2;
    pub const CLEAR_TARGET: i32 = 3;
    pub const DONE: i32 = 4;
    pub const ERROR: i32 = 5;
}

pub mod service_result {
    pub const FAILURE: i32 = 0;
    pub const SUCCESS: i32 = 1;
    pub const CONTINUE: i32 = 3;
}

const NODE_FIELDS: usize = 5;
const MAX_CHILDREN: i32 = 64;
pub const SYNC_FIELDS: usize = 11;
const SIGNAL_STRIDE: usize = 2;

#[derive(Clone, Copy, Default)]
struct Node {
    kind: i32,
    params: [i32; 3],
    first_child: usize,
    child_count: usize,
}

#[derive(Default)]
struct Tree {
    nodes: Vec<Node>,
    children: Vec<usize>,
}

#[derive(Clone, Copy)]
struct NodeState {
    timer: i32,
    count: i32,
    last: i32,
    last_x: i32,
    last_y: i32,
    last_z: i32,
}

impl Default for NodeState {
    fn default() -> Self {
        NodeState {
            timer: 0,
            count: 0,
            last: -1,
            last_x: -1,
            last_y: -1,
            last_z: -1,
        }
    }
}

struct Agent {
    tree: i32,
    x: i32,
    y: i32,
    z: i32,
    health: i32,
    pain: i32,
    food: i32,
    target: u32,
    target_x: i32,
    target_y: i32,
    target_z: i32,
    flags: u32,
    signals: u32,
    states: HashMap<usize, NodeState>,
    stack: Vec<Frame>,
    awaiting: Option<usize>,
}

impl Agent {
    fn new(tree: i32) -> Agent {
        Agent {
            tree,
            x: 0,
            y: 0,
            z: 0,
            health: 1000,
            pain: 0,
            food: 100,
            target: 0,
            target_x: 0,
            target_y: 0,
            target_z: 0,
            flags: 0,
            signals: 0,
            states: HashMap::new(),
            stack: Vec::new(),
            awaiting: None,
        }
    }
}

struct RawNode {
    fields: [i32; NODE_FIELDS],
    children: Vec<usize>,
}

fn parse_node(flat: &[f32], cursor: &mut usize, raw: &mut Vec<RawNode>) -> bool {
    if *cursor + 4 >= flat.len() {
        return false;
    }
    let id = raw.len();
    let fields: [i32; NODE_FIELDS] = std::array::from_fn(|i| flat[*cursor + i] as i32);
    raw.push(RawNode {
        fields,
        children: Vec::new(),
    });
    *cursor += NODE_FIELDS;
    let child_count = fields[4];
    if !(0..=MAX_CHILDREN).contains(&child_count) {
        return false;
    }
    for _ in 0..child_count {
        let child = raw.len();
        raw[id].children.push(child);
        if !parse_node(flat, cursor, raw) {
            return false;
        }
    }
    true
}

#[derive(Clone, Copy)]
struct Frame {
    node: usize,
    index: usize,
    entered: bool,
    child_result: i32,
    any_running: bool,
}

impl Frame {
    fn new(node: usize) -> Frame {
        Frame {
            node,
            index: 0,
            entered: false,
            child_result: status::FAILURE,
            any_running: false,
        }
    }
}

enum Step {
    Push(usize),
    Pop(i32),
    Await(i32),
}

struct Pass<'a> {
    now: i32,
    mirror: &'a GridMirror,
    out: &'a mut Vec<f32>,
}

impl Pass<'_> {
    fn emit(&mut self, node: usize, kind: i32, param: i32) {
        self.out.extend_from_slice(&[node as f32, kind as f32, param as f32]);
    }

    fn run(&mut self, agent: &mut Agent, tree: &Tree) {
        while let Some(&frame) = agent.stack.last() {
            let step = self.step(agent, tree, frame);
            match step {
                Step::Push(child) => {
                    if let Some(top) = agent.stack.last_mut() {
                        top.entered = true;
                    }
                    agent.stack.push(Frame::new(child));
                }
                Step::Pop(result) => {
                    agent.stack.pop();
                    match agent.stack.last_mut() {
                        Some(parent) => parent.child_result = result,
                        None => {
                            self.emit(0, intent::DONE, result);
                            return;
                        }
                    }
                }
                Step::Await(kind) => {
                    if let Some(top) = agent.stack.last_mut() {
                        top.entered = true;
                    }
                    agent.awaiting = Some(frame.node);
                    self.emit(frame.node, kind, 0);
                    return;
                }
            }
        }
    }

    fn step(&mut self, agent: &mut Agent, tree: &Tree, frame: Frame) -> Step {
        let id = frame.node;
        let node = tree.nodes[id];
        let [p0, p1, p2] = node.params;
        let children = &tree.children[node.first_child..node.first_child + node.child_count];
        let first = children.first().copied();
        let returned = frame.entered;
        let result = frame.child_result;
        match node.kind {
            node_type::SELECTOR => {
                let next = if returned {
                    if result != status::FAILURE {
                        return Step::Pop(result);
                    }
                    frame.index + 1
                } else {
                    0
                };
                self.advance(agent, children, next, status::FAILURE)
            }
            node_type::SEQUENCE => {
                let next = if returned {
                    if result != status::SUCCESS {
                        return Step::Pop(result);
                    }
                    frame.index + 1
                } else {
                    0
                };
                self.advance(agent, children, next, status::SUCCESS)
            }
            node_type::PARALLEL => {
                let next = if returned { frame.index + 1 } else { 0 };
                self.advance(agent, children, next, status::SUCCESS)
            }
            node_type::PARALLEL_FAIL_EARLY => {
                let next = if returned {
                    if result == status::FAILURE {
                        return Step::Pop(status::FAILURE);
                    }
                    if result == status::RUNNING {
                        if let Some(top) = agent.stack.last_mut() {
                            top.any_running = true;
                        }
                    }
                    frame.index + 1
                } else {
                    0
                };
                let any_running = agent.stack.last().map(|top| top.any_running).unwrap_or(false);
                let finished = if any_running { status::RUNNING } else { status::SUCCESS };
                self.advance(agent, children, next, finished)
            }
            node_type::ACTION => Step::Await(intent::ACTION),
            node_type::CONDITION => {
                let live = agent.flags & flag::TARGET_LIVE != 0 && agent.flags & flag::TARGET_UNTHOUGHT == 0;
                let met = match p0 {
                    condition::HAS_TARGET => live,
                    condition::FLEEING => live && agent.flags & flag::FLEEING != 0,
                    _ => false,
                };
                Step::Pop(if met != (p1 != 0) { status::SUCCESS } else { status::FAILURE })
            }
            node_type::TIMEOUT => {
                if returned {
                    agent.states.entry(id).or_default().last = result;
                    return Step::Pop(result);
                }
                let state = agent.states.entry(id).or_default();
                if state.last != status::RUNNING {
                    state.timer = self.now;
                }
                if self.now - state.timer > p0 {
                    state.last = status::FAILURE;
                    return Step::Pop(status::FAILURE);
                }
                Self::descend(first)
            }
            node_type::PROGRESS_PASS => {
                if returned {
                    return Step::Pop(result);
                }
                Self::descend(first)
            }
            node_type::STUCK_SENSOR => {
                if !returned {
                    agent.states.entry(id).or_default();
                    return Self::descend(first);
                }
                let (x, y, z) = (agent.x, agent.y, agent.z);
                let state = agent.states.entry(id).or_default();
                if result == status::SUCCESS || x != state.last_x || y != state.last_y || z != state.last_z {
                    state.last_x = x;
                    state.last_y = y;
                    state.last_z = z;
                    state.timer = 0;
                    return Step::Pop(result);
                }
                if state.timer == 0 {
                    state.timer = self.now;
                }
                if self.now - state.timer > p0 {
                    state.timer = 0;
                    state.last_x = -1;
                    state.last_y = -1;
                    state.last_z = -1;
                    self.emit(id, intent::CLEAR_PATH, 0);
                    return Step::Pop(status::FAILURE);
                }
                Step::Pop(result)
            }
            node_type::TARGET_PERSISTENCE => {
                if !returned {
                    agent.states.entry(id).or_default();
                    return Self::descend(first);
                }
                if result != status::RUNNING {
                    return Step::Pop(result);
                }
                let mirror = self.mirror;
                let (x, y, z) = (agent.x, agent.y, agent.z);
                let (target_x, target_y, target_z) = (agent.target_x, agent.target_y, agent.target_z);
                let target = agent.target;
                let state = agent.states.entry(id).or_default();
                if target == 0 {
                    state.timer = 0;
                    state.last = 0;
                    return Step::Pop(result);
                }
                if target as i32 != state.last {
                    state.last = target as i32;
                    state.timer = 0;
                    return Step::Pop(result);
                }
                let visible = z == target_z
                    && (x - target_x).abs().max((y - target_y).abs()) <= 15
                    && !mirror.los_blocked(x, y, z, target_x, target_y, target_z, false);
                if visible {
                    state.timer = 0;
                    return Step::Pop(result);
                }
                if state.timer == 0 {
                    state.timer = self.now;
                    return Step::Pop(result);
                }
                if self.now - state.timer > p0 {
                    state.last = 0;
                    state.timer = 0;
                    self.emit(id, intent::CLEAR_TARGET, 0);
                    return Step::Pop(status::FAILURE);
                }
                Step::Pop(result)
            }
            node_type::RETRY => {
                if !returned {
                    let state = agent.states.entry(id).or_default();
                    if state.timer > 0 && self.now - state.timer < p0 {
                        return Step::Pop(status::FAILURE);
                    }
                    return Self::descend(first);
                }
                let state = agent.states.entry(id).or_default();
                if result == status::FAILURE {
                    state.count += 1;
                    if state.count >= p1 {
                        state.timer = self.now;
                        state.count = 0;
                    }
                } else {
                    state.count = 0;
                }
                Step::Pop(result)
            }
            node_type::COOLDOWN => {
                if returned {
                    agent.states.entry(id).or_default().timer = self.now;
                    return Step::Pop(status::SUCCESS);
                }
                let state = agent.states.entry(id).or_default();
                if state.timer > 0 && self.now - state.timer < p0 {
                    return Step::Pop(status::SUCCESS);
                }
                Self::descend(first)
            }
            node_type::OBSERVER => {
                if returned {
                    return Step::Pop(result);
                }
                let bit = 1u32.wrapping_shl(p0 as u32);
                let fired = agent.signals & bit != 0;
                if fired {
                    agent.signals &= !bit;
                }
                match (p1 != 0, fired) {
                    (true, true) | (false, false) => Self::descend(first),
                    _ => Step::Pop(status::FAILURE),
                }
            }
            node_type::SERVICE_NATIVE => {
                if returned {
                    return Step::Pop(result);
                }
                let state = agent.states.entry(id).or_default();
                if self.now >= state.timer {
                    state.timer = self.now + p0;
                    let fire = match p1 {
                        monitor::HEALTH => agent.health < p2,
                        monitor::PAIN => agent.pain >= 900,
                        monitor::HUNGER => agent.food < p2,
                        _ => false,
                    };
                    if fire {
                        let slot = match p1 {
                            monitor::HEALTH => signal::LOW_HEALTH,
                            monitor::PAIN => signal::PAIN_CRITICAL,
                            _ => signal::HUNGRY,
                        };
                        agent.signals |= 1u32 << slot;
                    }
                }
                Self::descend(first)
            }
            node_type::SERVICE_INTENT => {
                if returned {
                    return Step::Pop(result);
                }
                let state = agent.states.entry(id).or_default();
                if self.now >= state.timer {
                    state.timer = self.now + p0;
                    return Step::Await(intent::SERVICE);
                }
                Self::descend(first)
            }
            _ => Step::Pop(status::FAILURE),
        }
    }

    fn descend(child: Option<usize>) -> Step {
        match child {
            Some(child) => Step::Push(child),
            None => Step::Pop(status::FAILURE),
        }
    }

    fn advance(&mut self, agent: &mut Agent, children: &[usize], next: usize, finished: i32) -> Step {
        match children.get(next) {
            Some(&child) => {
                if let Some(top) = agent.stack.last_mut() {
                    top.index = next;
                }
                Step::Push(child)
            }
            None => Step::Pop(finished),
        }
    }
}

#[derive(Default)]
pub struct BehaviorTreeEvaluator {
    trees: Vec<Tree>,
    agents: HashMap<u32, Agent>,
}

impl BehaviorTreeEvaluator {
    pub fn reset(&mut self) {
        self.trees = vec![Tree::default()];
        self.agents.clear();
    }

    pub fn load_tree(&mut self, flat: &[f32]) -> i32 {
        if self.trees.is_empty() {
            self.trees.push(Tree::default());
        }
        let mut raw = Vec::new();
        let mut cursor = 0;
        if !parse_node(flat, &mut cursor, &mut raw) || cursor != flat.len() {
            return -1;
        }
        let mut tree = Tree::default();
        for entry in &raw {
            let [kind, p0, p1, p2, _] = entry.fields;
            tree.nodes.push(Node {
                kind,
                params: [p0, p1, p2],
                first_child: tree.children.len(),
                child_count: entry.children.len(),
            });
            tree.children.extend_from_slice(&entry.children);
            if !(node_type::SELECTOR..=node_type::CONDITION).contains(&kind) {
                return -1;
            }
        }
        self.trees.push(tree);
        self.trees.len() as i32 - 1
    }

    pub fn tree_count(&self) -> i32 {
        self.trees.len() as i32
    }

    pub fn add_mob(&mut self, mob: u32, tree: i32) -> bool {
        if tree < 1 || tree >= self.trees.len() as i32 {
            return false;
        }
        self.agents.insert(mob, Agent::new(tree));
        true
    }

    pub fn remove_mob(&mut self, mob: u32) {
        self.agents.remove(&mob);
    }

    pub fn mob_count(&self) -> i32 {
        self.agents.len() as i32
    }

    pub fn signal(&mut self, flat: &[f32]) -> i32 {
        let mut applied = 0;
        for [mob, slot] in flat.as_chunks::<SIGNAL_STRIDE>().0 {
            let Some(agent) = self.agents.get_mut(&(*mob as u32)) else {
                continue;
            };
            let slot = *slot as i32;
            if !(1..=31).contains(&slot) {
                continue;
            }
            agent.signals |= 1u32 << slot;
            applied += 1;
        }
        applied
    }

    pub fn begin(&mut self, mob: u32, now: i32, sync: &[f32], mirror: &GridMirror, out: &mut Vec<f32>) -> bool {
        let Some(agent) = self.agents.get_mut(&mob) else {
            return false;
        };
        let Some(tree) = self.trees.get(agent.tree as usize) else {
            return false;
        };
        if tree.nodes.is_empty() || sync.len() != SYNC_FIELDS {
            return false;
        }
        let field = |index: usize| sync[index] as i32;
        agent.x = field(0);
        agent.y = field(1);
        agent.z = field(2);
        agent.health = field(3);
        agent.pain = field(4);
        agent.food = field(5);
        agent.target = sync[6] as u32;
        agent.target_x = field(7);
        agent.target_y = field(8);
        agent.target_z = field(9);
        agent.flags = sync[10] as u32;
        agent.awaiting = None;
        agent.stack.clear();
        agent.stack.push(Frame::new(0));
        Pass { now, mirror, out }.run(agent, tree);
        true
    }

    pub fn resume(&mut self, mob: u32, now: i32, node: usize, result: i32, flags: i32, mirror: &GridMirror, out: &mut Vec<f32>) -> bool {
        let Some(agent) = self.agents.get_mut(&mob) else {
            return false;
        };
        let Some(tree) = self.trees.get(agent.tree as usize) else {
            return false;
        };
        if agent.awaiting != Some(node) {
            return false;
        }
        agent.awaiting = None;
        if flags >= 0 {
            agent.flags = flags as u32;
        }
        let kind = tree.nodes[node].kind;
        let popped = if kind == node_type::SERVICE_INTENT {
            match result {
                service_result::CONTINUE => None,
                other => Some(other),
            }
        } else {
            Some(result)
        };
        match popped {
            Some(value) => {
                agent.stack.pop();
                match agent.stack.last_mut() {
                    Some(parent) => parent.child_result = value,
                    None => {
                        out.extend_from_slice(&[0.0, intent::DONE as f32, value as f32]);
                        return true;
                    }
                }
            }
            None => {
                let child = tree.nodes[node].first_child;
                match tree.children.get(child) {
                    Some(&first) => agent.stack.push(Frame::new(first)),
                    None => {
                        agent.stack.pop();
                        if let Some(parent) = agent.stack.last_mut() {
                            parent.child_result = status::FAILURE;
                        } else {
                            out.extend_from_slice(&[0.0, intent::DONE as f32, status::FAILURE as f32]);
                            return true;
                        }
                    }
                }
            }
        }
        Pass { now, mirror, out }.run(agent, tree);
        true
    }
}
