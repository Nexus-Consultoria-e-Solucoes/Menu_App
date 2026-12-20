const formats = {
  "image/jpeg": { kind: "photo", extension: "jpg" },
  "image/png": { kind: "photo", extension: "png" },
  "image/webp": { kind: "photo", extension: "webp" },
  "video/mp4": { kind: "video", extension: "mp4" },
  "video/webm": { kind: "video", extension: "webm" },
} as const;

export function mediaFormat(contentType: string) {
  return Object.hasOwn(formats, contentType) ? formats[contentType as keyof typeof formats] : null;
}

export const photoAccept = "image/jpeg,image/png,image/webp";
export const videoAccept = "video/mp4,video/webm";
export const productMediaAccept = `${photoAccept},${videoAccept}`;
