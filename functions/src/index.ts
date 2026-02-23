import { initializeApp } from "firebase-admin/app";
import { getStorage } from "firebase-admin/storage";
import { onDocumentDeleted } from "firebase-functions/v2/firestore";
import { setGlobalOptions } from "firebase-functions/v2/options";

initializeApp();

// Keep region consistent with your Storage
setGlobalOptions({ region: "us-central1" });

/**
 * SECURITY: Restrict deletions to a known safe Storage prefix.
 * Change this to match your app's upload folder convention.
 *
 * Examples:
 *  - "catches/"
 *  - `users/${uid}/catches/` (if you store uid in doc and validate it)
 */
const ALLOWED_PREFIX = "catches/";

// Simple path sanity checks to prevent path tricks or unexpected inputs.
function isSafeStoragePath(p: string): boolean {
  if (!p) return false;
  if (p.length > 512) return false; // avoid absurd paths
  if (p.startsWith("/")) return false;
  if (p.includes("..")) return false;
  if (p.includes("\\")) return false; // windows-style paths
  if (!p.startsWith(ALLOWED_PREFIX)) return false;
  return true;
}

export const deleteCatchPhotoOnCatchDelete = onDocumentDeleted(
  "catches/{catchId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const data = snap.data() as any;
    if (!data) return;

    const photoPath = data.photoPath as string | undefined;
    if (!photoPath) return;

    if (!isSafeStoragePath(photoPath)) {
      console.warn(
        `Refusing to delete photoPath (failed validation): ${String(photoPath)}`
      );
      return;
    }

    const bucket = getStorage().bucket();
    const file = bucket.file(photoPath);

    try {
      await file.delete();
      console.log(`Deleted photo: ${photoPath}`);
    } catch (err: any) {
      // Ignore if file already gone
      if (err?.code === 404) {
        console.log(`Photo already deleted: ${photoPath}`);
        return;
      }
      console.error(`Failed to delete photo: ${photoPath}`, err);
      throw err;
    }
  }
);