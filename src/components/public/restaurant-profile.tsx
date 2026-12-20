import Link from "next/link";
import Image from "next/image";
import { getUnitMenus } from "@/lib/public-menu";
import { unitAddress, unitPath, type PublicProfile, type PublicUnit } from "@/lib/public-profile";
import { profileSchema } from "@/lib/profile-seo";
import { paletteStyle } from "@/lib/theme/palettes";
import { typographyStyle } from "@/lib/theme/typography";
import { publicCopy, weekdays as days } from "@/lib/localization/pt-BR";
import { Icon } from "./illustrations";
import styles from "./restaurant-profile.module.css";

function Hours({ unit }: { unit: PublicUnit }) {
  if (!unit.hours.length) return null;
  return (
    <section>
      <h2>{publicCopy.profile.hours}</h2>
      <dl>
        {days.map((day, index) => {
          const slots = unit.hours.filter(hour => hour.day_of_week === index);
          if (!slots.length) return null;
          return (
            <div key={day}>
              <dt>{day}</dt>
              <dd>{slots.map(hour =>
                <div key={hour.opens_at + hour.closes_at}>
                  {hour.opens_at === hour.closes_at ? publicCopy.profile.allDay : `${hour.opens_at.slice(0, 5)} às ${hour.closes_at.slice(0, 5)}`}
                </div>
              )}</dd>
            </div>
          );
        })}
      </dl>
    </section>
  );
}

function contactLink(value: string) {
  if (/^https?:\/\//i.test(value)) return value;
  if (/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value)) return `mailto:${value}`;
  if (/^\+?[\d() .-]{8,}$/.test(value)) return `tel:${value.replace(/[^+\d]/g, "")}`;
}

function Contacts({ title, fields }: { title: string; fields: Record<string, unknown> }) {
  const entries = Object.entries(fields).flatMap(([key, raw]) => {
    if (typeof raw !== "string" || !raw.trim()) return [];
    const value = raw.trim();
    return [{ key, value, href: contactLink(value) }];
  });
  if (!entries.length) return null;
  return (
    <section>
      <h2>{title}</h2>
      <dl>
        {entries.map(({ key, value, href }) => (
          <div key={key}>
            <dt>{key.replaceAll("_", " ")}</dt>
            <dd>{href ? <a href={href}>{value}</a> : value}</dd>
          </div>
        ))}
      </dl>
    </section>
  );
}

export async function RestaurantProfile({ profile }: { profile: PublicProfile }) {
  const { brand, palette, unit } = profile;
  const menus = unit ? (await getUnitMenus(profile)).filter(menu => menu.availableNow) : [];
  const others = brand.units.filter(item => item.id !== unit?.id);
  return (
    <main className={styles.profile} style={{ ...paletteStyle(palette), ...typographyStyle(brand.theme.typography) }}>
      <script type="application/ld+json" dangerouslySetInnerHTML={{
        __html: JSON.stringify(profileSchema(profile)).replace(/</g, "\\u003c"),
      }} />
      <header>
        <div className={styles.wrap}>
          <nav aria-label={publicCopy.navigation}>
            <Link href="/"><Icon name="dish" />Menu App</Link>
            {unit && <><span aria-hidden="true">/</span><Link href={`/${brand.slug}`}>{brand.name}</Link></>}
          </nav>
          {brand.cover_path && <Image src={`/media/brand-cover/${brand.id}`} width={1200} height={360}
            alt="" unoptimized className="mb-5 max-h-64 w-full rounded-xl object-cover" />}
          {brand.logo_path && <Image src={`/media/brand-logo/${brand.id}`} width={88} height={88}
            alt={brand.name} unoptimized className="mb-4 size-20 rounded-full object-contain" />}
          {brand.cuisines.length > 0 && <p>{brand.cuisines.map(item => item.name).join(" · ")}</p>}
          <h1>{unit?.name ?? brand.name}</h1>
          {unit && unitAddress(unit) && <address><Icon name="pin" />{unitAddress(unit)}</address>}
          {!unit && brand.description && <p>{brand.description}</p>}
        </div>
      </header>
      <div className={`${styles.wrap} ${styles.info}`}>
        {unit && <>
          <section className={styles.units}>
            <h2>{publicCopy.profile.menus}</h2>
            {!menus.length && <p>{publicCopy.profile.noMenus}</p>}
            <ul>
              {menus.map(menu => (
                <li key={menu.id}>
                  <Link href={menu.href} prefetch={false}>
                    <div>
                      <h3>{menu.name}</h3>
                      {menu.description && <p>{menu.description}</p>}
                    </div>
                    <span><Icon name="arrow" /></span>
                  </Link>
                </li>
              ))}
            </ul>
          </section>
          <Hours unit={unit} />
          <Contacts title={publicCopy.profile.unitContacts} fields={unit.contacts} />
        </>}
        {!unit || others.length > 0 ? (
          <section className={styles.units}>
            <h2>{unit ? publicCopy.profile.otherUnits : publicCopy.profile.units}</h2>
            {!others.length && <p>{publicCopy.profile.noUnits}</p>}
            <ul>
              {others.map(item => (
                <li key={item.slug}>
                  <Link href={unitPath(brand, item)} prefetch={false}>
                    <div>
                      <h3>{item.name}</h3>
                      {unitAddress(item) && <p>{unitAddress(item)}</p>}
                    </div>
                    <span><Icon name="arrow" /></span>
                  </Link>
                </li>
              ))}
            </ul>
          </section>
        ) : null}
        {unit && (
          <section>
            <h2>{brand.name}</h2>
            {brand.description && <p>{brand.description}</p>}
            <Link className={styles.brandLink} href={`/${brand.slug}`}>{publicCopy.profile.discoverBrand} <Icon name="arrow" /></Link>
          </section>
        )}
        <Contacts title={publicCopy.profile.brandContacts} fields={brand.contacts} />
        <Contacts title={publicCopy.profile.socialLinks} fields={brand.social_links} />
      </div>
    </main>
  );
}
