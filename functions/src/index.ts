import { initializeApp } from "firebase-admin/app";
import { getStorage } from "firebase-admin/storage";
import { onDocumentDeleted } from "firebase-functions/v2/firestore";
import { setGlobalOptions } from "firebase-functions/v2/options";

initializeApp();

// Keep region consistent with your Storage
setGlobalOptions({ region: "us-central1" });

/**
 * App storage convention (from Flutter):
 *   users/<uid>/catches/<catchId>.jpg
 *
 * SECURITY:
 * - Only allow deletions under users/<uid>/catches/
 * - Reject suspicious paths
 */
function isSafeCatchPhotoPath(p: string): boolean {
  if (!p) return false;

  if (p.length > 512) return false;
  if (p.startsWith("/")) return false;
  if (p.includes("..")) return false;
  if (p.includes("\\")) return false;

  const parts = p.split("/");
  if (parts.length < 4) return false; // users/<uid>/catches/<file>

  if (parts[0] !== "users") return false;

  const uid = parts[1];
  if (!uid || uid.trim().length === 0) return false;

  if (parts[2] !== "catches") return false;

  const fileName = parts.slice(3).join("/");
  if (!fileName || fileName.trim().length === 0) return false;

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

    if (!isSafeCatchPhotoPath(photoPath)) {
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
      if (err?.code === 404) {
        console.log(`Photo already deleted: ${photoPath}`);
        return;
      }
      console.error(`Failed to delete photo: ${photoPath}`, err);
      throw err;
    }
  }
);