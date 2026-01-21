import { initializeApp } from "firebase-admin/app";
import { getStorage } from "firebase-admin/storage";
import { onDocumentDeleted } from "firebase-functions/v2/firestore";
import { setGlobalOptions } from "firebase-functions/v2/options";

initializeApp();

// Keep region consistent with your Storage (US)
setGlobalOptions({ region: "us-central1" });

export const deleteCatchPhotoOnCatchDelete = onDocumentDeleted(
  "catches/{catchId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const data = snap.data() as any;
    if (!data) return;

    const photoPath = data.photoPath as string | undefined;
    if (!photoPath) return;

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
      console.error("Failed to delete photo", err);
      throw err;
    }
  }
);
