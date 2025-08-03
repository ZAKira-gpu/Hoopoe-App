CREATE TABLE public.collections (
  id uuid NOT NULL DEFAULT extensions.uuid_generate_v4(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  description text,
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT collections_pkey PRIMARY KEY (id),
  CONSTRAINT collections_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

CREATE TABLE public.collection_articles (
  id uuid NOT NULL DEFAULT extensions.uuid_generate_v4(),
  collection_id uuid NOT NULL,
  article_id uuid NOT NULL,
  added_at timestamp with time zone DEFAULT timezone('utc'::text, now()),
  CONSTRAINT collection_articles_pkey PRIMARY KEY (id),
  CONSTRAINT collection_articles_collection_article_unique UNIQUE (collection_id, article_id),
  CONSTRAINT collection_articles_collection_id_fkey FOREIGN KEY (collection_id) REFERENCES public.collections(id) ON DELETE CASCADE,
  CONSTRAINT collection_articles_article_id_fkey FOREIGN KEY (article_id) REFERENCES public.articles(id) ON DELETE CASCADE
); 