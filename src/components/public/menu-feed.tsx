"use client";

import { useEffect, useMemo, useRef, useState, type FormEvent, type KeyboardEvent, type MouseEvent, type TouchEvent } from "react";
import Image from "next/image";
import Link from "next/link";
import type { PublicCategory, PublicProduct, PublicMedia } from "@/lib/public-menu";
import { formatPrice } from "@/lib/menu/pricing";
import { filterFeedProducts, orderCategories, resolveFeedSelection } from "@/lib/menu/feed";
import { market, publicCopy } from "@/lib/localization/pt-BR";
import { useFeedAnalytics } from "./feed-analytics";
import styles from "./feed.module.css";

const paths = {
  left: "m15 5-7 7 7 7", right: "m9 5 7 7-7 7", down: "m5 9 7 7 7-7", up: "m5 15 7-7 7 7",
  heart: "M12 21C-8 8 6-2 12 6c6-8 20 2 0 15Z", comment: "M4 17a9.5 9.5 0 1 1 4 3L3 22Z",
  search: "M17 17l5 5 M19 10.5a8.5 8.5 0 1 1-17 0 8.5 8.5 0 1 1 17 0", filter: "M2 7h4m4 0h12M2 17h12m4 0h4M6 5h4v4H6zM14 15h4v4h-4z",
  close: "m6 6 12 12M18 6 6 18", mute: "M3 9h4l5-5v16l-5-5H3z M16 10l5 5m0-5-5 5", sound: "M3 9h4l5-5v16l-5-5H3z M16 9q3 3 0 6M19 6q6 6 0 12", dish: "M2 18h20M4 15a8 8 0 0 1 16 0H4ZM12 7V4m-2 0h4",
  play: "M7 4v16l12-8Z", pause: "M8 5v14M16 5v14",
};
function Icon({ name }: { name: keyof typeof paths }) { return <svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"><path d={paths[name]} /></svg>; }
const money = (price: number) => formatPrice(price, market.locale, market.currency);

type Props = {
  restaurantId: string; unitId: string; menuId: string; menuHref: string; menuName: string; brandName: string; brandHref: string; unitName: string; unitHref: string; logo: string | null;
  outsideHours: boolean; otherMenus: { href: string; name: string }[]; categories: PublicCategory[]; products: PublicProduct[]; initialCategory: string | null;
  query: string; dietary: string; all: boolean; likedIds: string[]; authenticated: boolean; direct: boolean;
};
type Count = { likes: number; comments: number; liked: boolean };
type Comment = { id: string; name: string; body: string; createdAt: string; own: boolean };
type CommentData = Count & { displayName: string | null; entries: Comment[] };
type Drawer = "details" | "comments" | "search" | "login";

function initialSelection(props: Props) {
  return resolveFeedSelection(props.categories, props.products, props.initialCategory, props.direct || props.all);
}

function Media({ media, active, blocked }: { media: PublicMedia; active: boolean; blocked: boolean }) {
  const video = useRef<HTMLVideoElement>(null);
  const [muted, setMuted] = useState(true);
  const [playing, setPlaying] = useState(false);
  useEffect(() => {
    const element = video.current;
    if (!element) return;
    if (active && !blocked) void element.play().catch(() => {});
    else element.pause();
  }, [active, blocked]);
  return media.type === "photo" ? <Image src={media.url} alt={media.alt} fill unoptimized priority={active} sizes="(max-width: 740px) 100vw, 940px" className={styles.picture} />
    : <><video ref={video} src={media.url} aria-label={media.alt} playsInline muted={muted} preload={active ? "metadata" : "none"} className={styles.picture} onPlay={() => setPlaying(true)} onPause={() => setPlaying(false)} />
      {active && <div className={styles.mediaControls}><button type="button" onClick={() => setMuted(value => !value)} aria-label={muted ? "Ativar som" : "Silenciar"}><Icon name={muted ? "mute" : "sound"} /></button><button className={styles.playback} type="button" aria-label={playing ? "Pausar vídeo" : "Reproduzir vídeo"} onClick={() => { const element = video.current; if (element?.paused) void element.play().catch(() => {}); else element?.pause(); }}><Icon name={playing ? "pause" : "play"} /></button></div>}</>;
}

export function MenuFeed(props: Props) {
  const { categories, products, direct, restaurantId, unitId, menuId, authenticated } = props;
  const [categoryId, setCategoryId] = useState(() => initialSelection(props));
  const [query, setQuery] = useState(props.query);
  const [dietary, setDietary] = useState(props.dietary);
  const [position, setPosition] = useState(0);
  const [mediaIndex, setMediaIndex] = useState(0);
  const [drawer, setDrawer] = useState<Drawer | null>(null);
  const [drawerProduct, setDrawerProduct] = useState<PublicProduct | null>(null);
  const [counts, setCounts] = useState<Record<string, Count>>(() => Object.fromEntries(products.map(product => [product.id, { likes: product.likes, comments: product.comments, liked: props.likedIds.includes(product.id) }])));
  const [commentData, setCommentData] = useState<CommentData | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const commentsRequest = useRef(0);
  const feed = useRef<HTMLDivElement>(null);
  const categoryNav = useRef<HTMLElement>(null);
  const dialog = useRef<HTMLDialogElement>(null);
  const touch = useRef<{ x: number; y: number } | null>(null);
  const selection = categories.find(category => category.id === categoryId);
  const filtered = Boolean(query || dietary);
  const items = useMemo(() => filterFeedProducts(products, categories, categoryId, query, dietary, direct), [products, direct, categories, categoryId, query, dietary]);
  const focused = items[position] ?? items[0];
  const tags = [...new Map(products.flatMap(product => product.dietary.map(tag => [tag.slug, tag.name] as const))).entries()];
  useFeedAnalytics({ restaurantId, unitId, menuId }, filtered ? null : categoryId, focused?.id ?? null, direct);

  useEffect(() => {
    const panel = dialog.current;
    if (!panel) return;
    if (drawer && !panel.open) panel.showModal();
    else if (!drawer && panel.open) panel.close();
  }, [drawer]);
  useEffect(() => {
    categoryNav.current?.querySelector('[aria-current="page"]')?.scrollIntoView({ behavior: "instant", block: "nearest", inline: "nearest" });
  }, [categoryId, filtered]);

  function resetFeed() { setPosition(0); setMediaIndex(0); if (feed.current) feed.current.scrollTop = 0; }
  function selectCategory(event: MouseEvent<HTMLAnchorElement>, id: string | null) {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    setCategoryId(id); setQuery(""); setDietary(""); resetFeed();
    window.history.pushState(null, "", event.currentTarget.href);
  }
  useEffect(() => {
    function restore() {
      const url = new URL(window.location.href);
      const selected = categories.find(category => url.pathname === category.href);
      setCategoryId(selected?.id ?? (url.searchParams.get("todos") ? null : initialSelection(props)));
      setQuery(url.searchParams.get("q") ?? ""); setDietary(url.searchParams.get("alimentar") ?? "");
      setPosition(0); setMediaIndex(0); if (feed.current) feed.current.scrollTop = 0;
    }
    window.addEventListener("popstate", restore);
    return () => window.removeEventListener("popstate", restore);
  }, [categories, props]);

  function changeMedia(delta: number) {
    if (focused) setMediaIndex(index => Math.max(0, Math.min(focused.media.length - 1, index + delta)));
  }
  function jump(index: number) {
    if (index < 0 || index >= items.length) return;
    feed.current?.children[index]?.scrollIntoView({ block: "start", behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth" });
  }
  function onScroll() {
    const container = feed.current;
    if (!container) return;
    const center = container.getBoundingClientRect().top + container.clientHeight / 2;
    const index = Array.from(container.children).findIndex(child => child.getBoundingClientRect().bottom > center);
    if (index >= 0 && index !== position) {
      if (container.children[position]?.contains(document.activeElement)) {
        (container.children[index] as HTMLElement).focus({ preventScroll: true });
      }
      setPosition(index);
      setMediaIndex(0);
    }
  }
  function onKeys(event: KeyboardEvent<HTMLDivElement>) {
    if (event.target instanceof HTMLVideoElement) return;
    if (["ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown"].includes(event.key)) {
      event.preventDefault();
      if (event.key === "ArrowLeft" || event.key === "ArrowRight") changeMedia(event.key === "ArrowLeft" ? -1 : 1);
      else jump(position + (event.key === "ArrowUp" ? -1 : 1));
    }
  }
  function onTouchStart(event: TouchEvent) { touch.current = event.touches.length === 1 ? { x: event.touches[0].clientX, y: event.touches[0].clientY } : null; }
  function onTouchEnd(event: TouchEvent) {
    const start = touch.current; touch.current = null;
    if (!start || !event.changedTouches[0]) return;
    const x = event.changedTouches[0].clientX - start.x, y = event.changedTouches[0].clientY - start.y;
    if (Math.abs(x) > Math.max(45, Math.abs(y) * 1.4)) changeMedia(x < 0 ? 1 : -1);
  }
  function open(kind: Drawer, product: PublicProduct | null = focused ?? null) { setError(""); setDrawerProduct(product); setDrawer(kind); }
  function updateCounts(id: string, result: Partial<Count>) { setCounts(current => ({ ...current, [id]: { ...current[id], ...result } })); }
  async function loadComments(product: PublicProduct, offset = 0) {
    const request = ++commentsRequest.current;
    setBusy(true); setError("");
    try {
      const response = await fetch(`/api/engagement?${new URLSearchParams({ restaurantId, productId: product.id, offset: String(offset) })}`);
      const result = await response.json();
      if (!response.ok) throw new Error(result.message);
      if (request !== commentsRequest.current) return;
      setCommentData(current => ({ ...result, entries: offset ? [...(current?.entries ?? []), ...result.entries] : result.entries }));
      updateCounts(product.id, { likes: result.likes, comments: result.comments, liked: result.liked });
    } catch (failure) { if (request === commentsRequest.current) setError(failure instanceof Error ? failure.message : "Não foi possível carregar os comentários."); }
    finally { if (request === commentsRequest.current) setBusy(false); }
  }
  async function mutate(product: PublicProduct, action: Record<string, unknown>) {
    setBusy(true); setError("");
    try {
      const response = await fetch("/api/engagement", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ restaurantId, productId: product.id, ...action }) });
      const result = await response.json();
      if (response.status === 401) { open("login", product); return false; }
      if (!response.ok) throw new Error(result.message);
      updateCounts(product.id, { ...result, ...(action.action === "like" ? { liked: Boolean(action.liked) } : {}) });
      return true;
    } catch (failure) { setError(failure instanceof Error ? failure.message : "Não foi possível concluir a ação."); return false; }
    finally { setBusy(false); }
  }
  function like(product: PublicProduct) { if (!authenticated) open("login", product); else void mutate(product, { action: "like", liked: !counts[product.id].liked }); }
  function comments(product: PublicProduct) { setCommentData(null); open("comments", product); void loadComments(product); }
  async function submitComment(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!drawerProduct) return;
    const form = event.currentTarget, data = new FormData(form);
    if (await mutate(drawerProduct, { action: "comment", body: data.get("body"), name: data.get("name") })) { form.reset(); await loadComments(drawerProduct); }
  }
  function submitSearch(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    const term = String(data.get("q") ?? "").trim(), tag = String(data.get("alimentar") ?? "");
    setQuery(term); setDietary(tag); resetFeed(); setDrawer(null);
    const params = new URLSearchParams(); if (term) params.set("q", term); if (tag) params.set("alimentar", tag); if (!categoryId) params.set("todos", "1");
    window.history.pushState(null, "", `${selection?.href ?? props.menuHref}${params.size ? `?${params}` : ""}`);
  }
  function loginHref() { return `/login?${new URLSearchParams({ next: drawerProduct?.href ?? props.menuHref })}`; }

  return <>
    {!direct && <h1 className={styles.screenReader}>{props.menuName}</h1>}
    <header className={styles.header}>
      <div className={styles.bar}>
        <Link href={props.brandHref} className={styles.brand}>{props.logo ? <Image src={props.logo} alt="" width={42} height={42} unoptimized /> : <Icon name="dish" />}{props.brandName}</Link>
        <Link href={props.unitHref} className={styles.unit}>{props.unitName}</Link>
        {props.otherMenus.length > 0 && <details className={styles.switcher}><summary>{props.menuName}</summary>{props.otherMenus.map(menu => <Link href={menu.href} key={menu.href}>{menu.name}</Link>)}</details>}
        {!direct && <><button type="button" className={styles.icon} onClick={() => open("search")} aria-label="Buscar no cardápio"><Icon name="search" /></button><button type="button" className={styles.icon} onClick={() => open("search")} aria-label="Filtros alimentares"><Icon name="filter" /></button></>}
      </div>
      {direct ? <nav className={styles.nav}><Link href={props.menuHref}>{publicCopy.menu.back}</Link></nav> : <nav ref={categoryNav} className={styles.nav} aria-label="Categorias">
        {filtered && <a href={selection?.href ?? props.menuHref} onClick={event => selectCategory(event, categoryId)} className={styles.selected}>Limpar filtros ×</a>}
        {categories.filter(category => category.is_highlight).map(category => <a key={category.id} href={category.href} onClick={event => selectCategory(event, category.id)} aria-current={!filtered && categoryId === category.id ? "page" : undefined} className={!filtered && categoryId === category.id ? styles.selected : undefined}>{category.name}</a>)}
        <a href={`${props.menuHref}?todos=1`} onClick={event => selectCategory(event, null)} aria-current={!filtered && categoryId === null ? "page" : undefined} className={!filtered && categoryId === null ? styles.selected : undefined}>Todos</a>
        {orderCategories(categories).filter(({ category }) => !category.is_highlight).map(({ category, depth }) => <a key={category.id} href={category.href} onClick={event => selectCategory(event, category.id)} aria-current={!filtered && categoryId === category.id ? "page" : undefined} className={!filtered && categoryId === category.id ? styles.selected : undefined}>{depth > 0 && <span aria-hidden="true">› </span>}{category.name}</a>)}
      </nav>}
      {props.outsideHours && <p className={styles.notice}>{publicCopy.menu.outsideHours}</p>}
    </header>
    <div className={styles.feed} ref={feed} onScroll={onScroll} onKeyDown={onKeys} onTouchStart={onTouchStart} onTouchEnd={onTouchEnd} tabIndex={0} aria-label="Produtos. Use as setas verticais para trocar de produto e horizontais para trocar de mídia.">
      {items.map((product, index) => {
        const active = index === position, currentMedia = active ? mediaIndex : 0, media = product.media[currentMedia];
        const count = counts[product.id];
        return <article className={styles.card} key={product.id} aria-label={product.name} tabIndex={-1}>
          {media && <Media key={`${media.id}-${active}`} media={media} active={active} blocked={Boolean(drawer)} />}
          <div className={styles.shade} />
          <div className={styles.top}>
            {items.length > 1 && <span>{filtered ? "Resultados" : selection?.name ?? props.menuName} · {index + 1} de {items.length}</span>}
            {media && product.media.length > 1 && <span>{media.type === "video" ? "Vídeo" : "Foto"} {currentMedia + 1}/{product.media.length}</span>}
          </div>
          {active && product.media.length > 1 && <div className={styles.slides}><button type="button" aria-label="Mídia anterior" disabled={currentMedia === 0} onClick={() => changeMedia(-1)}><Icon name="left" /></button><button type="button" aria-label="Próxima mídia" disabled={currentMedia === product.media.length - 1} onClick={() => changeMedia(1)}><Icon name="right" /></button></div>}
          <div className={styles.bottom}>
            {product.media.length > 1 && <div className={styles.dots} aria-hidden="true">{product.media.map((entry, i) => <span className={currentMedia === i ? styles.dotActive : undefined} key={entry.id} />)}</div>}
            <div className={styles.captionRow}>
              <section className={styles.caption}>
                {direct ? <h1>{product.name}</h1> : <h2><Link href={product.href}>{product.name}</Link></h2>}
                {product.price !== null && <strong className={styles.price}>{money(product.price)}</strong>}
                {product.availability !== "available" && <strong className={styles.unavailable}>{publicCopy.menu.unavailable}</strong>}
                <p>{product.description}</p>
                <button className={styles.detailButton} type="button" onClick={() => open("details", product)}>Ver detalhes <Icon name="right" /></button>
              </section>
              <aside className={styles.actions} aria-label="Ações do produto">
                <button type="button" disabled={busy} aria-label={count.liked ? "Desfazer curtida" : "Curtir"} aria-pressed={count.liked} onClick={() => like(product)}><span className={count.liked ? styles.liked : undefined}><Icon name="heart" /></span><span>{count.likes}</span></button>
                <button type="button" onClick={() => comments(product)} aria-label={`Comentários (${count.comments})`}><Icon name="comment" /><span>{count.comments}</span></button>
                {items.length > 1 && <button type="button" className={styles.next} aria-label={index < items.length - 1 ? "Próximo produto" : "Voltar ao primeiro produto"} onClick={() => jump(index < items.length - 1 ? index + 1 : 0)}><Icon name={index < items.length - 1 ? "down" : "up"} /></button>}
              </aside>
            </div>
          </div>
        </article>;
      })}
      {!items.length && <div className={styles.empty}>{filtered ? publicCopy.menu.noResults : publicCopy.menu.empty}</div>}
    </div>
    {!drawer && error && <p role="alert" className={styles.toast}>{error}</p>}
    <dialog ref={dialog} className={styles.drawer} onClose={() => setDrawer(null)} aria-labelledby="drawer-title">
      <div className={styles.drawerHeader}><strong id="drawer-title">{drawer === "details" ? "Detalhes do produto" : drawer === "comments" ? "Comentários" : drawer === "login" ? "Entrar na conta" : "Buscar e filtrar"}</strong><button className={styles.icon} type="button" onClick={() => setDrawer(null)} aria-label="Fechar"><Icon name="close" /></button></div>
      {drawer === "details" && drawerProduct && <>
        {drawerProduct.media.find(media => media.type === "photo") && <Image className={styles.drawerImage} src={drawerProduct.media.find(media => media.type === "photo")!.url} width={600} height={350} unoptimized alt="" />}
        <h2>{drawerProduct.name}</h2><p>{drawerProduct.description}</p>
        {drawerProduct.availability !== "available" && <p className={styles.unavailable}>{publicCopy.menu.unavailable}</p>}
        {drawerProduct.dietary.length > 0 && <><h3>Características</h3><p>{drawerProduct.dietary.map(tag => tag.name).join(" · ")}</p></>}
        {(drawerProduct.price !== null || drawerProduct.variants.length > 0) && <><h3>{drawerProduct.price !== null ? "Opções e preços" : "Opções"}</h3>
          {drawerProduct.price !== null && <div className={styles.drawerRow}>Produto <strong>{money(drawerProduct.price)}</strong></div>}
          {drawerProduct.variants.map(item => <div className={styles.drawerRow} key={item.id}>{item.name}{item.price !== null && <strong>{money(item.price)}</strong>}</div>)}</>}
        <Link className={styles.drawerLink} href={drawerProduct.href}>Link do produto</Link>
      </>}
      {drawer === "comments" && drawerProduct && <>
        <h2>{drawerProduct.name}</h2>
        {commentData?.entries.map(comment => <article key={comment.id} className={styles.comment}><div className={styles.drawerRow}><strong>{comment.name}</strong><time dateTime={comment.createdAt}>{new Date(comment.createdAt).toLocaleDateString("pt-BR")}</time></div><p>{comment.body}</p>{comment.own && <button type="button" className={styles.textButton} disabled={busy} onClick={async () => { if (await mutate(drawerProduct, { action: "remove", commentId: comment.id })) await loadComments(drawerProduct); }}>Remover</button>}</article>)}
        {commentData && !commentData.entries.length && <p>Seja a primeira pessoa a comentar.</p>}
        {commentData && commentData.entries.length < commentData.comments && <button type="button" className={styles.textButton} disabled={busy} onClick={() => loadComments(drawerProduct, commentData.entries.length)}>Ver mais comentários</button>}
        {busy && <p role="status">Carregando…</p>}
        {authenticated && commentData ? <form onSubmit={submitComment} className={styles.form}>
          {!commentData.displayName && <label>Seu nome público<input name="name" autoComplete="nickname" required /></label>}
          <label>Comentário<textarea name="body" rows={3} required /></label><button className={styles.primary} disabled={busy} type="submit">Publicar comentário</button>
        </form> : !authenticated && <Link className={styles.primary} href={loginHref()}>Entrar para comentar</Link>}
      </>}
      {drawer === "login" && <><h2>Participe da conversa</h2><p>Entre na sua conta de cliente para curtir ou comentar.</p><Link className={styles.primary} href={loginHref()}>Entrar</Link></>}
      {drawer === "search" && <form className={styles.form} onSubmit={submitSearch}><label>Buscar por nome ou descrição<input autoFocus name="q" type="search" defaultValue={query} placeholder="Ex.: pizza" /></label><label>Características alimentares<select name="alimentar" defaultValue={dietary}><option value="">Todas</option>{tags.map(([slug, name]) => <option key={slug} value={slug}>{name}</option>)}</select></label><button type="submit" className={styles.primary}>Ver resultados</button></form>}
      {error && <p role="alert" className={styles.error}>{error}</p>}
    </dialog>
  </>;
}
