--
-- PostgreSQL database dump
--



SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: validar_categoria_adicional(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.validar_categoria_adicional() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.productos p
        JOIN public.categorias c USING (id_categoria)
        WHERE p.id_producto = NEW.id_adicional AND (c.es_topping OR c.es_sabor OR c.es_fruta)
    ) THEN
        RAISE EXCEPTION 'El adicional debe ser un topping, sabor o fruta';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.categorias WHERE id_categoria = NEW.id_categoria
            AND NOT es_topping AND NOT es_sabor AND NOT es_fruta
    ) THEN
        RAISE EXCEPTION 'El destino debe ser una categoria de productos de la carta';
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.validar_categoria_adicional() OWNER TO postgres;

--
-- Name: validar_precio_sabor(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.validar_precio_sabor() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM categorias WHERE id_categoria = NEW.id_categoria AND es_sabor)
       AND NEW.precio <> 0 THEN
        RAISE EXCEPTION 'Los sabores deben tener precio cero';
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.validar_precio_sabor() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: adicional_categorias; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.adicional_categorias (
    id_adicional integer NOT NULL,
    id_categoria integer NOT NULL
);


ALTER TABLE public.adicional_categorias OWNER TO postgres;

--
-- Name: TABLE adicional_categorias; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON TABLE public.adicional_categorias IS 'Categorias de carta que admiten cada topping o sabor. Sin filas, no se ofrece en caja.';


--
-- Name: auditoria; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.auditoria (
    id_auditoria bigint NOT NULL,
    tabla character varying(50) NOT NULL,
    id_registro integer,
    accion character varying(30) NOT NULL,
    id_usuario integer,
    usuario_nombre character varying(120),
    valor_anterior text,
    valor_nuevo text,
    detalle text,
    fecha timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.auditoria OWNER TO postgres;

--
-- Name: TABLE auditoria; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON TABLE public.auditoria IS 'Historial de cambios administrative. No tiene FK a proposito: el registroauditado puede desaparecer (por ejemplo una baja logica) y la traza se conserva.';


--
-- Name: auditoria_id_auditoria_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.auditoria_id_auditoria_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.auditoria_id_auditoria_seq OWNER TO postgres;

--
-- Name: auditoria_id_auditoria_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.auditoria_id_auditoria_seq OWNED BY public.auditoria.id_auditoria;


--
-- Name: cajas_turno; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cajas_turno (
    id_caja_turno integer NOT NULL,
    id_usuario integer NOT NULL,
    fecha_apertura timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    fecha_cierre timestamp without time zone,
    monto_inicial numeric(10,2) DEFAULT 0 NOT NULL,
    efectivo_contado numeric(10,2),
    total_ventas numeric(12,2) DEFAULT 0 NOT NULL,
    total_boletas integer DEFAULT 0 NOT NULL,
    total_efectivo numeric(12,2) DEFAULT 0 NOT NULL,
    total_digital numeric(12,2) DEFAULT 0 NOT NULL,
    diferencia numeric(10,2),
    observaciones character varying(300),
    estado character varying(20) DEFAULT 'ABIERTA'::character varying NOT NULL
);


ALTER TABLE public.cajas_turno OWNER TO postgres;

--
-- Name: TABLE cajas_turno; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON TABLE public.cajas_turno IS 'Turno de caja con arqueo. Cada venta queda pegada a su turno via ventas.id_caja_turno.';


--
-- Name: COLUMN cajas_turno.diferencia; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.cajas_turno.diferencia IS 'efectivo_contado - (monto_inicial + total_efectivo). Positivo = sobrante, negativo = faltante.';


--
-- Name: cajas_turno_id_caja_turno_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cajas_turno_id_caja_turno_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cajas_turno_id_caja_turno_seq OWNER TO postgres;

--
-- Name: cajas_turno_id_caja_turno_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cajas_turno_id_caja_turno_seq OWNED BY public.cajas_turno.id_caja_turno;


--
-- Name: categorias; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categorias (
    id_categoria integer NOT NULL,
    nombre character varying(50) NOT NULL,
    descripcion text,
    es_topping boolean DEFAULT false NOT NULL,
    es_sabor boolean DEFAULT false NOT NULL,
    es_fruta boolean DEFAULT false NOT NULL,
    CONSTRAINT ck_categoria_tipo_adicional CHECK (((((es_topping)::integer + (es_sabor)::integer) + (es_fruta)::integer) <= 1))
);


ALTER TABLE public.categorias OWNER TO postgres;

--
-- Name: COLUMN categorias.es_topping; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.categorias.es_topping IS 'TRUE si los productos de esta categoria son toppings, no platos. El POS los oculta de la carta y los ofrece como adicionales (punto 6).';


--
-- Name: COLUMN categorias.es_sabor; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.categorias.es_sabor IS 'Categoria de sabores gratuitos; no se vende como producto base.';


--
-- Name: COLUMN categorias.es_fruta; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.categorias.es_fruta IS 'Catalogo de frutas adicionales; no se vende como producto base.';


--
-- Name: categorias_id_categoria_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.categorias_id_categoria_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categorias_id_categoria_seq OWNER TO postgres;

--
-- Name: categorias_id_categoria_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.categorias_id_categoria_seq OWNED BY public.categorias.id_categoria;


--
-- Name: clientes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.clientes (
    id_cliente integer NOT NULL,
    tipo_documento character varying(20) DEFAULT 'SIN_DOC'::character varying,
    numero_documento character varying(20),
    nombre_razon_social character varying(150) DEFAULT 'CLIENTE GENERAL'::character varying NOT NULL,
    direccion character varying(200),
    email character varying(100),
    fecha_registro timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT clientes_tipo_documento_check CHECK (((tipo_documento)::text = ANY ((ARRAY['SIN_DOC'::character varying, 'DNI'::character varying, 'RUC'::character varying])::text[])))
);


ALTER TABLE public.clientes OWNER TO postgres;

--
-- Name: clientes_id_cliente_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.clientes_id_cliente_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.clientes_id_cliente_seq OWNER TO postgres;

--
-- Name: clientes_id_cliente_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.clientes_id_cliente_seq OWNED BY public.clientes.id_cliente;


--
-- Name: detalle_ventas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.detalle_ventas (
    id_detalle integer NOT NULL,
    id_venta integer NOT NULL,
    id_producto integer,
    nombre_producto character varying(150) NOT NULL,
    cantidad integer NOT NULL,
    precio_unitario numeric(10,2) NOT NULL,
    subtotal numeric(10,2) NOT NULL,
    toppings_detalle text DEFAULT ''::text,
    toppings_ids character varying(300),
    sabores_detalle text,
    sabores_ids text,
    notas character varying(300),
    frutas_detalle text,
    frutas_ids text,
    precio_base_unitario numeric(10,2),
    adicionales_cobrados text,
    CONSTRAINT ck_detalle_ventas_notas CHECK ((char_length((notas)::text) <= 300))
);


ALTER TABLE public.detalle_ventas OWNER TO postgres;

--
-- Name: COLUMN detalle_ventas.toppings_ids; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.detalle_ventas.toppings_ids IS 'CSV de ids de topping (ej. "21,24"). Permite devolver el topping al stock al anular. Reconstruido desde toppings_detalle en la migracion 02.';


--
-- Name: COLUMN detalle_ventas.sabores_detalle; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.detalle_ventas.sabores_detalle IS 'Nombres de los sabores al vender; preserva el comprobante historico.';


--
-- Name: COLUMN detalle_ventas.sabores_ids; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.detalle_ventas.sabores_ids IS 'CSV de ids de sabores para devolver su stock al anular.';


--
-- Name: COLUMN detalle_ventas.notas; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.detalle_ventas.notas IS 'Indicacion opcional por producto del pedido, hasta 300 caracteres; se conserva y se imprime en la boleta.';


--
-- Name: COLUMN detalle_ventas.frutas_detalle; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.detalle_ventas.frutas_detalle IS 'Nombres de frutas al vender; preserva el comprobante historico.';


--
-- Name: COLUMN detalle_ventas.frutas_ids; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.detalle_ventas.frutas_ids IS 'Ids CSV para restituir stock al anular, incluidas las frutas sin cobro.';


--
-- Name: COLUMN detalle_ventas.precio_base_unitario; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.detalle_ventas.precio_base_unitario IS 'Precio base al cobrar; NULL para ventas anteriores sin desglose verificable.';


--
-- Name: COLUMN detalle_ventas.adicionales_cobrados; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.detalle_ventas.adicionales_cobrados IS 'JSON de adicionales efectivamente cobrados por unidad: idProducto, nombreProducto y precioUnitario. Excluye incluidos y gratuitos.';


--
-- Name: detalle_ventas_id_detalle_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.detalle_ventas_id_detalle_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.detalle_ventas_id_detalle_seq OWNER TO postgres;

--
-- Name: detalle_ventas_id_detalle_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.detalle_ventas_id_detalle_seq OWNED BY public.detalle_ventas.id_detalle;


--
-- Name: metodos_pago; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.metodos_pago (
    id_metodo_pago integer NOT NULL,
    nombre_metodo character varying(50) NOT NULL,
    codigo character varying(30)
);


ALTER TABLE public.metodos_pago OWNER TO postgres;

--
-- Name: metodos_pago_id_metodo_pago_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.metodos_pago_id_metodo_pago_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.metodos_pago_id_metodo_pago_seq OWNER TO postgres;

--
-- Name: metodos_pago_id_metodo_pago_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.metodos_pago_id_metodo_pago_seq OWNED BY public.metodos_pago.id_metodo_pago;


--
-- Name: notas_credito; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.notas_credito (
    id_nota_credito integer NOT NULL,
    id_venta integer NOT NULL,
    numero_nota_credito character varying(30) NOT NULL,
    tipo_comprobante character varying(30) DEFAULT 'Nota de credito'::character varying NOT NULL,
    motivo character varying(200) NOT NULL,
    total_anulado numeric(12,2) NOT NULL,
    fecha_anulacion timestamp without time zone DEFAULT now() NOT NULL,
    id_usuario_anulacion integer
);


ALTER TABLE public.notas_credito OWNER TO postgres;

--
-- Name: notas_credito_id_nota_credito_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.notas_credito_id_nota_credito_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.notas_credito_id_nota_credito_seq OWNER TO postgres;

--
-- Name: notas_credito_id_nota_credito_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.notas_credito_id_nota_credito_seq OWNED BY public.notas_credito.id_nota_credito;


--
-- Name: parametros; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.parametros (
    clave character varying(40) NOT NULL,
    valor character varying(100) NOT NULL,
    descripcion character varying(200)
);


ALTER TABLE public.parametros OWNER TO postgres;

--
-- Name: producto_toppings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.producto_toppings (
    id_producto integer NOT NULL,
    id_topping integer NOT NULL
);


ALTER TABLE public.producto_toppings OWNER TO postgres;

--
-- Name: productos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.productos (
    id_producto integer NOT NULL,
    referencia character varying(30) NOT NULL,
    nombre_producto character varying(150) NOT NULL,
    descripcion text,
    precio numeric(10,2) NOT NULL,
    stock integer DEFAULT 0,
    id_categoria integer NOT NULL,
    estado character varying(20) DEFAULT 'Disponible'::character varying,
    url_imagen text DEFAULT 'lastulas.jpg'::text,
    fecha_creacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    activo boolean DEFAULT true NOT NULL,
    toppings_incluidos integer DEFAULT 0 NOT NULL,
    frutas_incluidas integer DEFAULT 0 NOT NULL,
    CONSTRAINT ck_productos_cupos_incluidos CHECK ((((toppings_incluidos >= 0) AND (toppings_incluidos <= 25)) AND ((frutas_incluidas >= 0) AND (frutas_incluidas <= 25)))),
    CONSTRAINT productos_estado_check CHECK (((estado)::text = ANY ((ARRAY['Disponible'::character varying, 'Stock bajo'::character varying, 'Agotado'::character varying])::text[]))),
    CONSTRAINT productos_precio_check CHECK ((precio >= (0)::numeric)),
    CONSTRAINT productos_stock_check CHECK ((stock >= 0))
);


ALTER TABLE public.productos OWNER TO postgres;

--
-- Name: COLUMN productos.estado; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.productos.estado IS 'Derivado del stock: 0 = Agotado, 1-10 = Stock bajo, 11+ = Disponible. No se edita a mano.';


--
-- Name: COLUMN productos.activo; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.productos.activo IS 'FALSE = producto dado de baja. Se conserva la fila para no romper el historial de detalle_ventas (punto 9).';


--
-- Name: COLUMN productos.toppings_incluidos; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.productos.toppings_incluidos IS 'Primeras selecciones de toppings incluidas por unidad; extras a precio de catalogo.';


--
-- Name: COLUMN productos.frutas_incluidas; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.productos.frutas_incluidas IS 'Primeras selecciones de frutas incluidas por unidad; independiente de toppings.';


--
-- Name: productos_id_producto_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.productos_id_producto_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.productos_id_producto_seq OWNER TO postgres;

--
-- Name: productos_id_producto_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.productos_id_producto_seq OWNED BY public.productos.id_producto;


--
-- Name: roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.roles (
    id_rol integer NOT NULL,
    nombre character varying(30) NOT NULL
);


ALTER TABLE public.roles OWNER TO postgres;

--
-- Name: roles_id_rol_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.roles_id_rol_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.roles_id_rol_seq OWNER TO postgres;

--
-- Name: roles_id_rol_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.roles_id_rol_seq OWNED BY public.roles.id_rol;


--
-- Name: seq_nota_credito; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.seq_nota_credito
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.seq_nota_credito OWNER TO postgres;

--
-- Name: tipos_comprobante; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tipos_comprobante (
    id_tipo_comprobante integer NOT NULL,
    nombre_comprobante character varying(50) NOT NULL,
    codigo character varying(30)
);


ALTER TABLE public.tipos_comprobante OWNER TO postgres;

--
-- Name: tipos_comprobante_id_tipo_comprobante_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.tipos_comprobante_id_tipo_comprobante_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.tipos_comprobante_id_tipo_comprobante_seq OWNER TO postgres;

--
-- Name: tipos_comprobante_id_tipo_comprobante_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.tipos_comprobante_id_tipo_comprobante_seq OWNED BY public.tipos_comprobante.id_tipo_comprobante;


--
-- Name: usuarios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.usuarios (
    id_usuario integer NOT NULL,
    nombre_completo character varying(120) NOT NULL,
    usuario_login character varying(50) NOT NULL,
    codigo_pin character varying(10) NOT NULL,
    id_rol integer NOT NULL,
    estado character varying(20) DEFAULT 'Activo'::character varying,
    fecha_creacion timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    pin_hash character varying(100),
    intentos_fallidos integer DEFAULT 0 NOT NULL,
    bloqueado_hasta timestamp without time zone,
    CONSTRAINT usuarios_estado_check CHECK (((estado)::text = ANY ((ARRAY['Activo'::character varying, 'Inactivo'::character varying])::text[])))
);


ALTER TABLE public.usuarios OWNER TO postgres;

--
-- Name: COLUMN usuarios.pin_hash; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.usuarios.pin_hash IS 'BCrypt del PIN. Si es NULL el usuario es legacy y se migra en su proximo login.';


--
-- Name: usuarios_id_usuario_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.usuarios_id_usuario_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.usuarios_id_usuario_seq OWNER TO postgres;

--
-- Name: usuarios_id_usuario_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.usuarios_id_usuario_seq OWNED BY public.usuarios.id_usuario;


--
-- Name: ventas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ventas (
    id_venta integer NOT NULL,
    numero_serie character varying(10) DEFAULT 'B001'::character varying,
    numero_correlativo integer NOT NULL,
    id_usuario integer DEFAULT 2,
    cliente_nombre character varying(150) DEFAULT 'CLIENTE GENERAL'::character varying NOT NULL,
    cliente_documento character varying(20) DEFAULT ''::character varying,
    tipo_comprobante character varying(50) NOT NULL,
    metodo_pago character varying(50) NOT NULL,
    monto_efectivo numeric(10,2) DEFAULT 0.00,
    monto_digital numeric(10,2) DEFAULT 0.00,
    total numeric(10,2) NOT NULL,
    fecha_venta timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    estado character varying(20) DEFAULT 'EMITIDA'::character varying NOT NULL,
    fecha_anulacion timestamp without time zone,
    motivo_anulacion character varying(200),
    id_usuario_anulacion integer,
    subtotal numeric(12,2) NOT NULL,
    igv numeric(12,2) NOT NULL,
    vuelto numeric(12,2) DEFAULT 0 NOT NULL,
    id_caja_turno integer,
    clave_idempotencia character varying(36),
    huella_idempotencia character varying(64),
    tasa_igv numeric(10,6),
    CONSTRAINT ck_ventas_estado CHECK (((estado)::text = ANY ((ARRAY['EMITIDA'::character varying, 'ANULADA'::character varying])::text[]))),
    CONSTRAINT ck_ventas_idempotencia_pair CHECK ((((clave_idempotencia IS NULL) AND (huella_idempotencia IS NULL)) OR ((clave_idempotencia IS NOT NULL) AND (huella_idempotencia IS NOT NULL))))
);


ALTER TABLE public.ventas OWNER TO postgres;

--
-- Name: COLUMN ventas.tipo_comprobante; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.tipo_comprobante IS 'Codigo canonico: BOLETA_SIMPLE, BOLETA_DNI o FACTURA. Ver enum TipoComprobante.';


--
-- Name: COLUMN ventas.metodo_pago; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.metodo_pago IS 'Codigo canonico: EFECTIVO, POS, YAPE, PLIN o EFECTIVO_COMBINADO. Ver enum MetodoPago.';


--
-- Name: COLUMN ventas.estado; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.estado IS 'EMITIDA o ANULADA. Una venta anulada NUNCA se borra.';


--
-- Name: COLUMN ventas.subtotal; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.subtotal IS 'Base imponible sin IGV. Se deriva del total cobrado, no se envia desde el navegador.';


--
-- Name: COLUMN ventas.igv; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.igv IS 'Impuesto. total - subtotal.';


--
-- Name: COLUMN ventas.id_caja_turno; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.id_caja_turno IS 'Turno de caja al que pertenece esta venta (punto 11). NULL si se cobro sin turno abierto.';


--
-- Name: COLUMN ventas.clave_idempotencia; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.clave_idempotencia IS 'UUID del intento de cobro; UNIQUE para que el reintento no duplique la venta.';


--
-- Name: COLUMN ventas.huella_idempotencia; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.huella_idempotencia IS 'SHA-256 del cuerpo del cobro para impedir reutilizar la clave con otros datos.';


--
-- Name: COLUMN ventas.tasa_igv; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.ventas.tasa_igv IS 'Tasa aplicada al cobro; preserva el desglose original para consulta y reintentos.';


--
-- Name: ventas_id_venta_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ventas_id_venta_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ventas_id_venta_seq OWNER TO postgres;

--
-- Name: ventas_id_venta_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ventas_id_venta_seq OWNED BY public.ventas.id_venta;


--
-- Name: ventas_nota_venta_correlativo_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ventas_nota_venta_correlativo_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ventas_nota_venta_correlativo_seq OWNER TO postgres;

--
-- Name: SEQUENCE ventas_nota_venta_correlativo_seq; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON SEQUENCE public.ventas_nota_venta_correlativo_seq IS 'Numeración interna NV01 para notas de venta; independiente del correlativo de boletas.';


--
-- Name: ventas_numero_correlativo_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ventas_numero_correlativo_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ventas_numero_correlativo_seq OWNER TO postgres;

--
-- Name: ventas_numero_correlativo_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ventas_numero_correlativo_seq OWNED BY public.ventas.numero_correlativo;


--
-- Name: auditoria id_auditoria; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auditoria ALTER COLUMN id_auditoria SET DEFAULT nextval('public.auditoria_id_auditoria_seq'::regclass);


--
-- Name: cajas_turno id_caja_turno; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cajas_turno ALTER COLUMN id_caja_turno SET DEFAULT nextval('public.cajas_turno_id_caja_turno_seq'::regclass);


--
-- Name: categorias id_categoria; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias ALTER COLUMN id_categoria SET DEFAULT nextval('public.categorias_id_categoria_seq'::regclass);


--
-- Name: clientes id_cliente; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes ALTER COLUMN id_cliente SET DEFAULT nextval('public.clientes_id_cliente_seq'::regclass);


--
-- Name: detalle_ventas id_detalle; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.detalle_ventas ALTER COLUMN id_detalle SET DEFAULT nextval('public.detalle_ventas_id_detalle_seq'::regclass);


--
-- Name: metodos_pago id_metodo_pago; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.metodos_pago ALTER COLUMN id_metodo_pago SET DEFAULT nextval('public.metodos_pago_id_metodo_pago_seq'::regclass);


--
-- Name: notas_credito id_nota_credito; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notas_credito ALTER COLUMN id_nota_credito SET DEFAULT nextval('public.notas_credito_id_nota_credito_seq'::regclass);


--
-- Name: productos id_producto; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos ALTER COLUMN id_producto SET DEFAULT nextval('public.productos_id_producto_seq'::regclass);


--
-- Name: roles id_rol; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles ALTER COLUMN id_rol SET DEFAULT nextval('public.roles_id_rol_seq'::regclass);


--
-- Name: tipos_comprobante id_tipo_comprobante; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipos_comprobante ALTER COLUMN id_tipo_comprobante SET DEFAULT nextval('public.tipos_comprobante_id_tipo_comprobante_seq'::regclass);


--
-- Name: usuarios id_usuario; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios ALTER COLUMN id_usuario SET DEFAULT nextval('public.usuarios_id_usuario_seq'::regclass);


--
-- Name: ventas id_venta; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ventas ALTER COLUMN id_venta SET DEFAULT nextval('public.ventas_id_venta_seq'::regclass);


--
-- Name: ventas numero_correlativo; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ventas ALTER COLUMN numero_correlativo SET DEFAULT nextval('public.ventas_numero_correlativo_seq'::regclass);


--
-- Name: adicional_categorias adicional_categorias_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.adicional_categorias
    ADD CONSTRAINT adicional_categorias_pkey PRIMARY KEY (id_adicional, id_categoria);


--
-- Name: auditoria auditoria_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_pkey PRIMARY KEY (id_auditoria);


--
-- Name: cajas_turno cajas_turno_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cajas_turno
    ADD CONSTRAINT cajas_turno_pkey PRIMARY KEY (id_caja_turno);


--
-- Name: categorias categorias_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_nombre_key UNIQUE (nombre);


--
-- Name: categorias categorias_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_pkey PRIMARY KEY (id_categoria);


--
-- Name: clientes clientes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.clientes
    ADD CONSTRAINT clientes_pkey PRIMARY KEY (id_cliente);


--
-- Name: detalle_ventas detalle_ventas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.detalle_ventas
    ADD CONSTRAINT detalle_ventas_pkey PRIMARY KEY (id_detalle);


--
-- Name: metodos_pago metodos_pago_nombre_metodo_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.metodos_pago
    ADD CONSTRAINT metodos_pago_nombre_metodo_key UNIQUE (nombre_metodo);


--
-- Name: metodos_pago metodos_pago_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.metodos_pago
    ADD CONSTRAINT metodos_pago_pkey PRIMARY KEY (id_metodo_pago);


--
-- Name: notas_credito notas_credito_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notas_credito
    ADD CONSTRAINT notas_credito_pkey PRIMARY KEY (id_nota_credito);


--
-- Name: parametros parametros_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parametros
    ADD CONSTRAINT parametros_pkey PRIMARY KEY (clave);


--
-- Name: producto_toppings producto_toppings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_toppings
    ADD CONSTRAINT producto_toppings_pkey PRIMARY KEY (id_producto, id_topping);


--
-- Name: productos productos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_pkey PRIMARY KEY (id_producto);


--
-- Name: productos productos_referencia_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_referencia_key UNIQUE (referencia);


--
-- Name: roles roles_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_nombre_key UNIQUE (nombre);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id_rol);


--
-- Name: tipos_comprobante tipos_comprobante_nombre_comprobante_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipos_comprobante
    ADD CONSTRAINT tipos_comprobante_nombre_comprobante_key UNIQUE (nombre_comprobante);


--
-- Name: tipos_comprobante tipos_comprobante_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipos_comprobante
    ADD CONSTRAINT tipos_comprobante_pkey PRIMARY KEY (id_tipo_comprobante);


--
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id_usuario);


--
-- Name: usuarios usuarios_usuario_login_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_usuario_login_key UNIQUE (usuario_login);


--
-- Name: ventas ventas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT ventas_pkey PRIMARY KEY (id_venta);


--
-- Name: idx_usuarios_bloqueado_hasta; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_usuarios_bloqueado_hasta ON public.usuarios USING btree (bloqueado_hasta) WHERE (bloqueado_hasta IS NOT NULL);


--
-- Name: ix_adicional_categorias_categoria; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_adicional_categorias_categoria ON public.adicional_categorias USING btree (id_categoria);


--
-- Name: ix_auditoria_fecha; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_auditoria_fecha ON public.auditoria USING btree (fecha DESC);


--
-- Name: ix_auditoria_tabla; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_auditoria_tabla ON public.auditoria USING btree (tabla, id_registro);


--
-- Name: ix_caja_turno_usuario_fecha; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_caja_turno_usuario_fecha ON public.cajas_turno USING btree (id_usuario, fecha_apertura DESC);


--
-- Name: ix_categorias_es_topping; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_categorias_es_topping ON public.categorias USING btree (es_topping);


--
-- Name: ix_productos_activo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_productos_activo ON public.productos USING btree (activo);


--
-- Name: ix_ventas_caja_turno; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_ventas_caja_turno ON public.ventas USING btree (id_caja_turno);


--
-- Name: ix_ventas_estado_fecha; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_ventas_estado_fecha ON public.ventas USING btree (estado, fecha_venta DESC);


--
-- Name: ix_ventas_usuario_fecha; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_ventas_usuario_fecha ON public.ventas USING btree (id_usuario, fecha_venta DESC);


--
-- Name: ux_caja_turno_abierta; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX ux_caja_turno_abierta ON public.cajas_turno USING btree (id_usuario) WHERE ((estado)::text = 'ABIERTA'::text);


--
-- Name: ux_metodos_pago_codigo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX ux_metodos_pago_codigo ON public.metodos_pago USING btree (codigo) WHERE (codigo IS NOT NULL);


--
-- Name: ux_notas_credito_numero; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX ux_notas_credito_numero ON public.notas_credito USING btree (numero_nota_credito);


--
-- Name: ux_notas_credito_venta; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX ux_notas_credito_venta ON public.notas_credito USING btree (id_venta);


--
-- Name: ux_tipos_comprobante_codigo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX ux_tipos_comprobante_codigo ON public.tipos_comprobante USING btree (codigo) WHERE (codigo IS NOT NULL);


--
-- Name: ux_ventas_clave_idempotencia; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX ux_ventas_clave_idempotencia ON public.ventas USING btree (clave_idempotencia) WHERE (clave_idempotencia IS NOT NULL);


--
-- Name: adicional_categorias trg_validar_categoria_adicional; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_validar_categoria_adicional BEFORE INSERT OR UPDATE ON public.adicional_categorias FOR EACH ROW EXECUTE FUNCTION public.validar_categoria_adicional();


--
-- Name: productos trg_validar_precio_sabor; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_validar_precio_sabor BEFORE INSERT OR UPDATE OF precio, id_categoria ON public.productos FOR EACH ROW EXECUTE FUNCTION public.validar_precio_sabor();


--
-- Name: adicional_categorias adicional_categorias_id_adicional_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.adicional_categorias
    ADD CONSTRAINT adicional_categorias_id_adicional_fkey FOREIGN KEY (id_adicional) REFERENCES public.productos(id_producto) ON DELETE CASCADE;


--
-- Name: adicional_categorias adicional_categorias_id_categoria_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.adicional_categorias
    ADD CONSTRAINT adicional_categorias_id_categoria_fkey FOREIGN KEY (id_categoria) REFERENCES public.categorias(id_categoria) ON DELETE CASCADE;


--
-- Name: cajas_turno fk_caja_turno_usuario; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cajas_turno
    ADD CONSTRAINT fk_caja_turno_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuarios(id_usuario);


--
-- Name: detalle_ventas fk_detalle_venta; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.detalle_ventas
    ADD CONSTRAINT fk_detalle_venta FOREIGN KEY (id_venta) REFERENCES public.ventas(id_venta) ON DELETE CASCADE;


--
-- Name: productos fk_producto_categoria; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria) REFERENCES public.categorias(id_categoria);


--
-- Name: usuarios fk_usuario_rol; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT fk_usuario_rol FOREIGN KEY (id_rol) REFERENCES public.roles(id_rol);


--
-- Name: ventas fk_ventas_usuario_anulacion; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT fk_ventas_usuario_anulacion FOREIGN KEY (id_usuario_anulacion) REFERENCES public.usuarios(id_usuario);


--
-- Name: notas_credito notas_credito_id_usuario_anulacion_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notas_credito
    ADD CONSTRAINT notas_credito_id_usuario_anulacion_fkey FOREIGN KEY (id_usuario_anulacion) REFERENCES public.usuarios(id_usuario);


--
-- Name: notas_credito notas_credito_id_venta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notas_credito
    ADD CONSTRAINT notas_credito_id_venta_fkey FOREIGN KEY (id_venta) REFERENCES public.ventas(id_venta);


--
-- Name: producto_toppings producto_toppings_id_producto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_toppings
    ADD CONSTRAINT producto_toppings_id_producto_fkey FOREIGN KEY (id_producto) REFERENCES public.productos(id_producto) ON DELETE CASCADE;


--
-- Name: producto_toppings producto_toppings_id_topping_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.producto_toppings
    ADD CONSTRAINT producto_toppings_id_topping_fkey FOREIGN KEY (id_topping) REFERENCES public.productos(id_producto) ON DELETE CASCADE;


--
-- Name: adicional_categorias; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.adicional_categorias ENABLE ROW LEVEL SECURITY;

--
-- Name: auditoria; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.auditoria ENABLE ROW LEVEL SECURITY;

--
-- Name: cajas_turno; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.cajas_turno ENABLE ROW LEVEL SECURITY;

--
-- Name: categorias; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.categorias ENABLE ROW LEVEL SECURITY;

--
-- Name: clientes; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.clientes ENABLE ROW LEVEL SECURITY;

--
-- Name: detalle_ventas; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.detalle_ventas ENABLE ROW LEVEL SECURITY;

--
-- Name: metodos_pago; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.metodos_pago ENABLE ROW LEVEL SECURITY;

--
-- Name: notas_credito; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.notas_credito ENABLE ROW LEVEL SECURITY;

--
-- Name: parametros; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.parametros ENABLE ROW LEVEL SECURITY;

--
-- Name: producto_toppings; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.producto_toppings ENABLE ROW LEVEL SECURITY;

--
-- Name: productos; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.productos ENABLE ROW LEVEL SECURITY;

--
-- Name: roles; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;

--
-- Name: tipos_comprobante; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.tipos_comprobante ENABLE ROW LEVEL SECURITY;

--
-- Name: usuarios; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;

--
-- Name: ventas; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.ventas ENABLE ROW LEVEL SECURITY;

--
-- Name: FUNCTION validar_categoria_adicional(); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.validar_categoria_adicional() TO anon;
GRANT ALL ON FUNCTION public.validar_categoria_adicional() TO authenticated;
GRANT ALL ON FUNCTION public.validar_categoria_adicional() TO service_role;


--
-- Name: FUNCTION validar_precio_sabor(); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.validar_precio_sabor() TO anon;
GRANT ALL ON FUNCTION public.validar_precio_sabor() TO authenticated;
GRANT ALL ON FUNCTION public.validar_precio_sabor() TO service_role;


--
-- Name: TABLE adicional_categorias; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.adicional_categorias TO anon;
GRANT ALL ON TABLE public.adicional_categorias TO authenticated;
GRANT ALL ON TABLE public.adicional_categorias TO service_role;


--
-- Name: TABLE auditoria; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.auditoria TO anon;
GRANT ALL ON TABLE public.auditoria TO authenticated;
GRANT ALL ON TABLE public.auditoria TO service_role;


--
-- Name: SEQUENCE auditoria_id_auditoria_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.auditoria_id_auditoria_seq TO anon;
GRANT ALL ON SEQUENCE public.auditoria_id_auditoria_seq TO authenticated;
GRANT ALL ON SEQUENCE public.auditoria_id_auditoria_seq TO service_role;


--
-- Name: TABLE cajas_turno; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.cajas_turno TO anon;
GRANT ALL ON TABLE public.cajas_turno TO authenticated;
GRANT ALL ON TABLE public.cajas_turno TO service_role;


--
-- Name: SEQUENCE cajas_turno_id_caja_turno_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.cajas_turno_id_caja_turno_seq TO anon;
GRANT ALL ON SEQUENCE public.cajas_turno_id_caja_turno_seq TO authenticated;
GRANT ALL ON SEQUENCE public.cajas_turno_id_caja_turno_seq TO service_role;


--
-- Name: TABLE categorias; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.categorias TO anon;
GRANT ALL ON TABLE public.categorias TO authenticated;
GRANT ALL ON TABLE public.categorias TO service_role;


--
-- Name: SEQUENCE categorias_id_categoria_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.categorias_id_categoria_seq TO anon;
GRANT ALL ON SEQUENCE public.categorias_id_categoria_seq TO authenticated;
GRANT ALL ON SEQUENCE public.categorias_id_categoria_seq TO service_role;


--
-- Name: TABLE clientes; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.clientes TO anon;
GRANT ALL ON TABLE public.clientes TO authenticated;
GRANT ALL ON TABLE public.clientes TO service_role;


--
-- Name: SEQUENCE clientes_id_cliente_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.clientes_id_cliente_seq TO anon;
GRANT ALL ON SEQUENCE public.clientes_id_cliente_seq TO authenticated;
GRANT ALL ON SEQUENCE public.clientes_id_cliente_seq TO service_role;


--
-- Name: TABLE detalle_ventas; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.detalle_ventas TO anon;
GRANT ALL ON TABLE public.detalle_ventas TO authenticated;
GRANT ALL ON TABLE public.detalle_ventas TO service_role;


--
-- Name: SEQUENCE detalle_ventas_id_detalle_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.detalle_ventas_id_detalle_seq TO anon;
GRANT ALL ON SEQUENCE public.detalle_ventas_id_detalle_seq TO authenticated;
GRANT ALL ON SEQUENCE public.detalle_ventas_id_detalle_seq TO service_role;


--
-- Name: TABLE metodos_pago; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.metodos_pago TO anon;
GRANT ALL ON TABLE public.metodos_pago TO authenticated;
GRANT ALL ON TABLE public.metodos_pago TO service_role;


--
-- Name: SEQUENCE metodos_pago_id_metodo_pago_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.metodos_pago_id_metodo_pago_seq TO anon;
GRANT ALL ON SEQUENCE public.metodos_pago_id_metodo_pago_seq TO authenticated;
GRANT ALL ON SEQUENCE public.metodos_pago_id_metodo_pago_seq TO service_role;


--
-- Name: TABLE notas_credito; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.notas_credito TO anon;
GRANT ALL ON TABLE public.notas_credito TO authenticated;
GRANT ALL ON TABLE public.notas_credito TO service_role;


--
-- Name: SEQUENCE notas_credito_id_nota_credito_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.notas_credito_id_nota_credito_seq TO anon;
GRANT ALL ON SEQUENCE public.notas_credito_id_nota_credito_seq TO authenticated;
GRANT ALL ON SEQUENCE public.notas_credito_id_nota_credito_seq TO service_role;


--
-- Name: TABLE parametros; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.parametros TO anon;
GRANT ALL ON TABLE public.parametros TO authenticated;
GRANT ALL ON TABLE public.parametros TO service_role;


--
-- Name: TABLE producto_toppings; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.producto_toppings TO anon;
GRANT ALL ON TABLE public.producto_toppings TO authenticated;
GRANT ALL ON TABLE public.producto_toppings TO service_role;


--
-- Name: TABLE productos; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.productos TO anon;
GRANT ALL ON TABLE public.productos TO authenticated;
GRANT ALL ON TABLE public.productos TO service_role;


--
-- Name: SEQUENCE productos_id_producto_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.productos_id_producto_seq TO anon;
GRANT ALL ON SEQUENCE public.productos_id_producto_seq TO authenticated;
GRANT ALL ON SEQUENCE public.productos_id_producto_seq TO service_role;


--
-- Name: TABLE roles; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.roles TO anon;
GRANT ALL ON TABLE public.roles TO authenticated;
GRANT ALL ON TABLE public.roles TO service_role;


--
-- Name: SEQUENCE roles_id_rol_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.roles_id_rol_seq TO anon;
GRANT ALL ON SEQUENCE public.roles_id_rol_seq TO authenticated;
GRANT ALL ON SEQUENCE public.roles_id_rol_seq TO service_role;


--
-- Name: SEQUENCE seq_nota_credito; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.seq_nota_credito TO anon;
GRANT ALL ON SEQUENCE public.seq_nota_credito TO authenticated;
GRANT ALL ON SEQUENCE public.seq_nota_credito TO service_role;


--
-- Name: TABLE tipos_comprobante; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.tipos_comprobante TO anon;
GRANT ALL ON TABLE public.tipos_comprobante TO authenticated;
GRANT ALL ON TABLE public.tipos_comprobante TO service_role;


--
-- Name: SEQUENCE tipos_comprobante_id_tipo_comprobante_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.tipos_comprobante_id_tipo_comprobante_seq TO anon;
GRANT ALL ON SEQUENCE public.tipos_comprobante_id_tipo_comprobante_seq TO authenticated;
GRANT ALL ON SEQUENCE public.tipos_comprobante_id_tipo_comprobante_seq TO service_role;


--
-- Name: TABLE usuarios; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.usuarios TO anon;
GRANT ALL ON TABLE public.usuarios TO authenticated;
GRANT ALL ON TABLE public.usuarios TO service_role;


--
-- Name: SEQUENCE usuarios_id_usuario_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.usuarios_id_usuario_seq TO anon;
GRANT ALL ON SEQUENCE public.usuarios_id_usuario_seq TO authenticated;
GRANT ALL ON SEQUENCE public.usuarios_id_usuario_seq TO service_role;


--
-- Name: TABLE ventas; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON TABLE public.ventas TO anon;
GRANT ALL ON TABLE public.ventas TO authenticated;
GRANT ALL ON TABLE public.ventas TO service_role;


--
-- Name: SEQUENCE ventas_id_venta_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.ventas_id_venta_seq TO anon;
GRANT ALL ON SEQUENCE public.ventas_id_venta_seq TO authenticated;
GRANT ALL ON SEQUENCE public.ventas_id_venta_seq TO service_role;


--
-- Name: SEQUENCE ventas_nota_venta_correlativo_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.ventas_nota_venta_correlativo_seq TO anon;
GRANT ALL ON SEQUENCE public.ventas_nota_venta_correlativo_seq TO authenticated;
GRANT ALL ON SEQUENCE public.ventas_nota_venta_correlativo_seq TO service_role;


--
-- Name: SEQUENCE ventas_numero_correlativo_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON SEQUENCE public.ventas_numero_correlativo_seq TO anon;
GRANT ALL ON SEQUENCE public.ventas_numero_correlativo_seq TO authenticated;
GRANT ALL ON SEQUENCE public.ventas_numero_correlativo_seq TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR SEQUENCES; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR FUNCTIONS; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO service_role;


--
-- PostgreSQL database dump complete
--
