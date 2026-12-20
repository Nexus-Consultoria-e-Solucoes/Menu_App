"use client";

import { useRef, useState, type FormEvent } from "react";
import { useRouter } from "next/navigation";
import { Upload } from "tus-js-client";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";
import { getSupabasePublicConfig } from "@/lib/supabase/config";
import { mediaFormat, photoAccept, productMediaAccept, videoAccept } from "@/lib/media/formats";
import { createBrowserId } from "@/lib/browser-id";
import { Field, Notice } from "@/components/admin";

const chunkSize = 6 * 1024 * 1024;

type Props = {
  bucket: "restaurant-assets" | "menu-media-originals";
  pathPrefix: string;
  maxPhotoBytes: number;
  maxVideoBytes?: number;
  onUploaded: (path: string, alt: string) => Promise<{ error: string | null }>;
  label: string;
};

async function resumableUpload(file: File, bucket: string, path: string, accessToken: string, reportProgress: (progress: number) => void) {
  const { url, publishableKey } = getSupabasePublicConfig();
  const endpoint = new URL(url);
  if (endpoint.hostname.endsWith(".supabase.co") && !endpoint.hostname.endsWith(".storage.supabase.co")) {
    endpoint.hostname = endpoint.hostname.replace(".supabase.co", ".storage.supabase.co");
  }
  endpoint.pathname = "/storage/v1/upload/resumable";

  await new Promise<void>((resolve, reject) => {
    const upload = new Upload(file, {
      endpoint: endpoint.toString(),
      retryDelays: [0, 3000, 5000, 10000, 20000],
      chunkSize,
      headers: { authorization: `Bearer ${accessToken}`, apikey: publishableKey },
      metadata: { bucketName: bucket, objectName: path, contentType: file.type },
      fingerprint: async () => `${bucket}/${path}/${file.size}/${file.lastModified}`,
      uploadDataDuringCreation: true,
      removeFingerprintOnSuccess: true,
      onProgress: (sent, total) => reportProgress(Math.round((sent / total) * 100)),
      onSuccess: () => resolve(),
      onError: reject,
    });

    upload.findPreviousUploads().then((previous) => {
      if (previous.length) upload.resumeFromPreviousUpload(previous[0]);
      upload.start();
    }).catch(reject);
  });
}

export function MediaUpload({ bucket, pathPrefix, maxPhotoBytes, maxVideoBytes, onUploaded, label }: Props) {
  const router = useRouter();
  const [file, setFile] = useState<File | null>(null);
  const [alt, setAlt] = useState("");
  const [busy, setBusy] = useState(false);
  const [progress, setProgress] = useState(0);
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const pending = useRef<{ file: File; path: string; uploaded: boolean } | null>(null);

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!file || busy) return;
    setMessage(null); setError(null); setProgress(0);
    const format = mediaFormat(file.type);
    const maxBytes = format?.kind === "photo" ? maxPhotoBytes : maxVideoBytes;
    if (!format || !maxBytes || !file.size || file.size > maxBytes) {
      setError("O formato ou o tamanho do arquivo não é permitido.");
      return;
    }

    setBusy(true);
    const client = createSupabaseBrowserClient();
    if (pending.current?.file !== file) pending.current = { file, path: `${pathPrefix}/${createBrowserId()}.${format.extension}`, uploaded: false };
    const uploadState = pending.current;
    const path = uploadState.path;

    try {
      if (!uploadState.uploaded && file.size > chunkSize) {
        const { data } = await client.auth.getSession();
        if (!data.session) throw new Error("Sua sessão expirou. Entre novamente.");
        await resumableUpload(file, bucket, path, data.session.access_token, setProgress);
      } else if (!uploadState.uploaded) {
        const { error: uploadError } = await client.storage.from(bucket).upload(path, file, { contentType: file.type, upsert: true });
        if (uploadError) throw uploadError;
        setProgress(100);
      }
      uploadState.uploaded = true;

      const result = await onUploaded(path, alt);
      if (result.error) {
        await client.storage.from(bucket).remove([path]);
        pending.current = null;
        throw new Error(result.error);
      }

      pending.current = null;
      setMessage("Arquivo original salvo.");
      setFile(null); setAlt("");
      router.refresh();
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : "Não foi possível enviar o arquivo.");
    } finally { setBusy(false); }
  }

  const accept = maxPhotoBytes && maxVideoBytes ? productMediaAccept : maxVideoBytes ? videoAccept : photoAccept;
  const formatHints = [maxPhotoBytes && `JPEG, PNG ou WebP até ${maxPhotoBytes / 1_000_000} MB`, maxVideoBytes && `MP4 ou WebM até ${maxVideoBytes / 1_000_000} MB`].filter(Boolean).join(" · ");

  return <form onSubmit={submit} className="grid gap-3 rounded-lg border border-gray-200 p-4">
    {message && <Notice tone="success">{message}</Notice>}
    {error && <Notice tone="error">{error}</Notice>}
    <Field label={label} hint={formatHints}>
      <input type="file" accept={accept} disabled={busy} onChange={(event) => { setFile(event.target.files?.[0] ?? null); pending.current = null; }} />
    </Field>
    {bucket === "menu-media-originals" && <Field label="Descrição alternativa"><input value={alt} disabled={busy} onChange={(event) => setAlt(event.target.value)} /></Field>}
    {busy && <progress aria-label="Progresso do upload" value={progress} max={100} className="w-full" />}
    <button type="submit" disabled={busy || !file} className="rounded-md bg-[#155844] px-4 py-2 font-medium text-white disabled:opacity-50">{busy ? "Enviando..." : "Enviar arquivo"}</button>
  </form>;
}
