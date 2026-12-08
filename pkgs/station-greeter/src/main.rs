//! A minimal greetd login screen. At the top left, Station, the smiley from
//! the DMS bar (modules/home/dms-plugins/stationSmiley), spins as ASCII art.
//! Below it are "login:" with the user name filled in and "password:", which
//! has the focus and shows a star per character.
//!
//! Keys: type to edit the focused field, Backspace, Ctrl+U to clear it, Tab
//! or the arrow keys to switch fields, Enter to log in.
//!
//! Usage: station-greeter <default user> <session command...>
//!
//! It talks to greetd over its socket (GREETD_SOCK). Each message is a 32-bit
//! length in native byte order followed by that many bytes of JSON. See
//! greetd-ipc(7).

use crossterm::{
    cursor,
    event::{self, Event, KeyCode, KeyEvent, KeyEventKind, KeyModifiers},
    queue,
    style::{Color, Print, ResetColor, SetBackgroundColor, SetForegroundColor},
    terminal::{self, Clear, ClearType},
};
use serde_json::{json, Value};
use std::io::{self, Read, Write};
use std::os::unix::net::UnixStream;
use std::time::Duration;

// Size of the smiley in characters. Characters are about twice as tall as
// they are wide, so it is twice as wide as it is tall to look round.
const ART_H: usize = 21;
const ART_W: usize = 42;
// From dark to bright.
const RAMP: &[u8] = b".,-~:;=!*#$@";
// Pure black (256-color 16). The Linux console maps it to palette color 0,
// which main sets to black.
const BLACK: Color = Color::AnsiValue(16);
// Console color 4, the accent (cornflower).
const ACCENT: Color = Color::DarkBlue;
const TEXT: Color = Color::Grey;

struct Greetd(UnixStream);

impl Greetd {
    fn send(&mut self, msg: Value) -> io::Result<Value> {
        let data = serde_json::to_vec(&msg)?;
        self.0.write_all(&(data.len() as u32).to_ne_bytes())?;
        self.0.write_all(&data)?;
        let mut len = [0u8; 4];
        self.0.read_exact(&mut len)?;
        let mut buf = vec![0u8; u32::from_ne_bytes(len) as usize];
        self.0.read_exact(&mut buf)?;
        Ok(serde_json::from_slice(&buf)?)
    }

    /// Log in and start the session. The inner error is shown on screen.
    fn login(
        &mut self,
        user: &str,
        password: &str,
        cmd: &[String],
    ) -> io::Result<Result<(), String>> {
        let mut reply = self.send(json!({"type": "create_session", "username": user}))?;
        while reply["type"] == "auth_message" {
            let response = match reply["auth_message_type"].as_str() {
                Some("secret") => json!(password),
                Some("visible") => json!(""),
                _ => Value::Null,
            };
            reply =
                self.send(json!({"type": "post_auth_message_response", "response": response}))?;
        }

        if reply["type"] == "success" {
            reply = self.send(json!({"type": "start_session", "cmd": cmd, "env": []}))?;
            if reply["type"] == "success" {
                return Ok(Ok(()));
            }
        }

        self.send(json!({"type": "cancel_session"}))?;
        Ok(Err(if reply["error_type"] == "auth_error" {
            "wrong password".to_string()
        } else {
            reply["description"]
                .as_str()
                .unwrap_or("login failed")
                .to_string()
        }))
    }
}

/// Whether (x, y) on the flat face, -1 to 1 with y down, is an eye or the
/// mouth. The same shapes as onFeature in StationSmiley.qml.
fn on_feature(x: f64, y: f64, half: f64) -> bool {
    for ex in [-0.28, 0.28] {
        let dx = (x - ex) / 0.1;
        let dy = (y + 0.28) / 0.24;
        if dx * dx + dy * dy <= 1.0 {
            return true;
        }
    }
    let angle = y.atan2(x);
    if (x.hypot(y) - 0.6).abs() <= half && (0.436..=2.705).contains(&angle) {
        return true;
    }
    let ax = x.abs();
    if (ax - 0.544).hypot(y - 0.254) <= half {
        return true;
    }
    let t = (((ax - 0.48) * 0.12 + (y - 0.2) * 0.11) / 0.0265).clamp(0.0, 1.0);
    (ax - 0.48 - 0.12 * t).hypot(y - 0.2 - 0.11 * t) <= half
}

/// The smiley as a lit ball turned sideways by yaw, as lines of text. Like
/// paintFace in StationSmiley.qml: each character is a point on the ball, and
/// turning it back tells where it is on the face. He has a second face on
/// the back, so a half turn already shows a face again.
fn render(yaw: f64) -> Vec<String> {
    let (sa, ca) = yaw.sin_cos();
    (0..ART_H)
        .map(|j| {
            (0..ART_W)
                .map(|i| {
                    let u = (i as f64 + 0.5) / ART_W as f64 * 2.0 - 1.0;
                    let v = (j as f64 + 0.5) / ART_H as f64 * 2.0 - 1.0;
                    let r2 = u * u + v * v;
                    if r2 > 1.0 {
                        return ' ';
                    }
                    let z = (1.0 - r2).sqrt();
                    let x1 = u * ca - z * sa;
                    let z1 = u * sa + z * ca;
                    // The back face is mirrored, so it reads the right way round.
                    if on_feature(if z1 > 0.0 { x1 } else { -x1 }, v, 0.07) {
                        return ' ';
                    }
                    // Light from the upper left.
                    let light = (-0.45 * u - 0.55 * v + 0.7 * z).max(0.0);
                    let k = ((light * RAMP.len() as f64) as usize).min(RAMP.len() - 1);
                    RAMP[k] as char
                })
                .collect()
        })
        .collect()
}

struct Screen {
    user: String,
    password: String,
    on_password: bool,
    message: String,
}

impl Screen {
    fn draw(&self, out: &mut impl Write, yaw: f64) -> io::Result<()> {
        queue!(
            out,
            cursor::Hide,
            SetBackgroundColor(BLACK),
            SetForegroundColor(ACCENT)
        )?;
        for (row, line) in render(yaw).iter().enumerate() {
            queue!(out, cursor::MoveTo(0, row as u16), Print(line))?;
        }

        let top = ART_H as u16 + 1;
        let stars = "*".repeat(self.password.chars().count());
        let lines = [
            format!("login: {}", self.user),
            format!("password: {stars}"),
            String::new(),
            self.message.clone(),
        ];
        queue!(out, SetForegroundColor(TEXT))?;
        for (k, line) in lines.iter().enumerate() {
            queue!(
                out,
                cursor::MoveTo(0, top + k as u16),
                Clear(ClearType::UntilNewLine),
                Print(line)
            )?;
        }

        // The cursor at the end of the focused field.
        let (row, col) = if self.on_password {
            (top + 1, lines[1].chars().count())
        } else {
            (top, lines[0].chars().count())
        };
        queue!(out, cursor::MoveTo(col as u16, row), cursor::Show)?;
        out.flush()
    }

    fn field(&mut self) -> &mut String {
        if self.on_password {
            &mut self.password
        } else {
            &mut self.user
        }
    }
}

fn run(out: &mut impl Write, greetd: &mut Greetd, user: String, cmd: &[String]) -> io::Result<()> {
    let mut screen = Screen {
        user,
        password: String::new(),
        on_password: true,
        message: String::new(),
    };
    let mut yaw = 0.0;
    loop {
        screen.draw(out, yaw)?;
        yaw += 0.06;
        if !event::poll(Duration::from_millis(33))? {
            continue;
        }
        match event::read()? {
            Event::Key(KeyEvent {
                code,
                modifiers,
                kind: KeyEventKind::Press,
                ..
            }) => {
                let ctrl = modifiers.contains(KeyModifiers::CONTROL);
                match code {
                    KeyCode::Char('u') if ctrl => screen.field().clear(),
                    KeyCode::Char(c) if !ctrl => screen.field().push(c),
                    KeyCode::Backspace => {
                        screen.field().pop();
                    }
                    KeyCode::Tab | KeyCode::BackTab | KeyCode::Up | KeyCode::Down => {
                        screen.on_password = !screen.on_password;
                    }
                    KeyCode::Enter if !screen.on_password => screen.on_password = true,
                    KeyCode::Enter => {
                        screen.message = "logging in...".to_string();
                        screen.draw(out, yaw)?;
                        match greetd.login(screen.user.trim(), &screen.password, cmd)? {
                            Ok(()) => return Ok(()),
                            Err(error) => {
                                screen.message = error;
                                screen.password.clear();
                            }
                        }
                    }
                    _ => {}
                }
            }
            Event::Resize(..) => queue!(out, SetBackgroundColor(BLACK), Clear(ClearType::All))?,
            _ => {}
        }
    }
}

fn main() -> io::Result<()> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let Some((user, cmd)) = args.split_first() else {
        eprintln!("usage: station-greeter <default user> <session command...>");
        std::process::exit(2);
    };
    let socket = std::env::var("GREETD_SOCK").expect("GREETD_SOCK is not set");
    let mut greetd = Greetd(UnixStream::connect(socket)?);

    let mut out = io::stdout();
    terminal::enable_raw_mode()?;
    // On the Linux console, make palette color 0 pure black. Other terminals
    // ignore this.
    write!(out, "\x1b]P0000000")?;
    queue!(out, SetBackgroundColor(BLACK), Clear(ClearType::All))?;

    let result = run(&mut out, &mut greetd, user.clone(), cmd);

    // Put the terminal back: normal mode, normal palette and colors.
    terminal::disable_raw_mode()?;
    write!(out, "\x1b]R")?;
    queue!(
        out,
        ResetColor,
        Clear(ClearType::All),
        cursor::MoveTo(0, 0),
        cursor::Show
    )?;
    out.flush()?;
    result
}
