//! MimicSync: the co-op sync transform comparison, in Rust.
//! GDScript falls back to its own implementation when this extension is missing,
//! so a build without the library still plays exactly the same.

use godot::builtin::{Transform3D, Vector3};
use godot::prelude::*;

#[derive(GodotClass)]
#[class(init)]
pub struct MimicSync;

#[godot_api]
impl MimicSync {
    /// Same meaning as net.gd's same_state(): sub-2mm moves and ~1-degree
    /// turns (with matching scale) count as "not moved".
    #[func]
    fn tf_same(&self, a: Transform3D, b: Transform3D) -> bool {
        if a.origin.distance_squared_to(b.origin) > 0.000004 {
            return false;
        }
        let (ax, ay, az) = (a.basis.x, a.basis.y, a.basis.z);
        let (bx, by, bz) = (b.basis.x, b.basis.y, b.basis.z);
        if (ax.length() - bx.length()).abs() > 0.002
            || (ay.length() - by.length()).abs() > 0.002
            || (az.length() - bz.length()).abs() > 0.002
        {
            return false;
        }
        ax.normalized().dot(bx.normalized()) > 0.9995
            && ay.normalized().dot(by.normalized()) > 0.9995
            && az.normalized().dot(bz.normalized()) > 0.9995
    }
}

struct MimicSyncExtension;

#[gdextension]
unsafe impl ExtensionLibrary for MimicSyncExtension {}
