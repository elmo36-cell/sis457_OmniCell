// Scripts propios de OmniCell.

// Densidad de los listados: cómoda o compacta, recordada en el navegador.
// El atributo va en <html>, así el CSS ajusta el alto de las filas.
(function () {
    const clave = 'omnicell-densidad';

    function leer() {
        try {
            return localStorage.getItem(clave) === 'compacta' ? 'compacta' : 'comoda';
        } catch (e) {
            return 'comoda';
        }
    }

    function aplicar(modo) {
        document.documentElement.setAttribute('data-densidad', modo);

        const boton = document.getElementById('btn-densidad');

        if (!boton) {
            return;
        }

        const compacta = modo === 'compacta';

        boton.title = compacta
            ? 'Densidad compacta (clic para ampliar las filas)'
            : 'Densidad cómoda (clic para compactar las filas)';

        boton.querySelector('i').className = compacta
            ? 'bi bi-arrows-expand'
            : 'bi bi-arrows-collapse';
    }

    function iniciar() {
        aplicar(leer());
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', iniciar);
    } else {
        iniciar();
    }

    document.addEventListener('click', function (evento) {
        const boton = evento.target.closest('#btn-densidad');

        if (!boton) {
            return;
        }

        const nuevo = document.documentElement.getAttribute('data-densidad') === 'compacta'
            ? 'comoda'
            : 'compacta';

        try {
            localStorage.setItem(clave, nuevo);
        } catch (e) {
            // Si el navegador bloquea el almacenamiento, la densidad dura la visita.
        }

        aplicar(nuevo);
    });
})();

// Barra de módulos: los desplegables son <details> nativos, así abren y cierran
// sin JavaScript. Aquí se cierran al elegir una opción, al tocar fuera y con
// Escape, queda abierto uno por vez aunque el navegador ignore el atributo name,
// y cada panel se corre hacia adentro si su pestaña lo dejaría fuera de pantalla.
(function () {

    const nav = document.querySelector('.module-nav');

    if (!nav) {
        return;
    }

    const margen = 8;

    function cerrar() {
        nav.querySelectorAll('details[open]').forEach(function (detalle) {
            detalle.open = false;
        });
    }

    // El panel se abre bajo su pestaña; si se sale por la derecha se corre a la
    // izquierda lo justo para quedar dentro de la pantalla. En pantallas angostas
    // el CSS ya lo ancla a la barra, así que ahí no se corre.
    function acomodar(detalle) {

        const panel = detalle.querySelector('.nav-dropdown');

        if (!panel) {
            return;
        }

        panel.style.removeProperty('--nav-shift');

        if (window.innerWidth <= 760) {
            return;
        }

        const ancho = document.documentElement.clientWidth;
        const izquierda = detalle.getBoundingClientRect().left;
        const bordeDerecho = izquierda + panel.offsetWidth;
        let corrimiento = 0;

        if (bordeDerecho > ancho - margen) {
            corrimiento = ancho - margen - bordeDerecho;
        }

        if (izquierda + corrimiento < margen) {
            corrimiento = margen - izquierda;
        }

        if (corrimiento !== 0) {
            panel.style.setProperty('--nav-shift', corrimiento + 'px');
        }
    }

    nav.querySelectorAll('details.nav-group-wrap').forEach(function (detalle) {
        detalle.addEventListener('toggle', function () {
            if (detalle.open) {
                acomodar(detalle);
            }
        });
    });

    window.addEventListener('resize', function () {
        nav.querySelectorAll('details[open]').forEach(function (detalle) {
            acomodar(detalle);
        });
    });

    nav.addEventListener('click', function (evento) {

        const grupo = evento.target.closest('details.nav-group-wrap');

        if (grupo) {
            nav.querySelectorAll('details[open]').forEach(function (detalle) {
                if (detalle !== grupo) {
                    detalle.open = false;
                }
            });
        }

        // Al elegir una opción se cierra antes de navegar.
        if (evento.target.closest('.nav-dropdown-item')) {
            cerrar();
        }
    });

    document.addEventListener('click', function (evento) {
        if (!evento.target.closest('.module-nav')) {
            cerrar();
        }
    });

    document.addEventListener('keydown', function (evento) {
        if (evento.key === 'Escape') {
            cerrar();
        }
    });
})();

// Buscador de desplegables: el campo con data-filtra escribe el nombre y el
// <select> indicado se queda solo con las opciones que coinciden, sin
// distinguir mayúsculas ni tildes. Se usa en los formularios de venta y compra
// para encontrar al cliente, al proveedor o al producto sin recorrer la lista.
(function () {

    const campos = document.querySelectorAll('input[data-filtra]');

    if (campos.length === 0) {
        return;
    }

    function normalizar(texto) {
        return String(texto || '')
            .toLowerCase()
            .normalize('NFD')
            .replace(/[^a-z0-9 ]/g, '')
            .trim();
    }

    campos.forEach(function (campo) {

        const destino = document.querySelector(campo.dataset.filtra);

        if (!destino) {
            return;
        }

        // La lista que mandó el servidor se guarda intacta para poder filtrarla
        // y volver a mostrarla al borrar la búsqueda.
        const todas = Array.prototype.map.call(destino.options, function (opcion) {
            return opcion.cloneNode(true);
        });

        const vacia = todas.filter(function (opcion) { return opcion.value === ''; })[0] || null;
        const reales = todas.filter(function (opcion) { return opcion.value !== ''; });

        function filtrar() {
            const termino = normalizar(campo.value);
            const elegido = destino.value;

            destino.innerHTML = '';

            if (vacia) {
                destino.appendChild(vacia.cloneNode(true));
            }

            let visibles = 0;

            reales.forEach(function (opcion) {
                const texto = normalizar(opcion.textContent + ' ' + (opcion.dataset.texto || ''));

                if (termino.length === 0 || texto.indexOf(termino) >= 0 || opcion.value === elegido) {
                    destino.appendChild(opcion.cloneNode(true));
                    visibles += 1;
                }
            });

            if (visibles === 0) {
                const ninguna = document.createElement('option');
                ninguna.textContent = '— Sin coincidencias —';
                ninguna.disabled = true;
                destino.appendChild(ninguna);
            }

            // Lo ya elegido se conserva aunque el nuevo filtro no lo muestre.
            destino.value = elegido;
        }

        campo.addEventListener('input', filtrar);
        campo.addEventListener('search', filtrar);

        // Enter en el buscador no debe enviar el formulario del documento.
        campo.addEventListener('keydown', function (evento) {
            if (evento.key === 'Enter') {
                evento.preventDefault();
            }
        });
    });
})();

// Ficha de una venta o una compra: el ojo del listado la abre en una ventana
// sobre la página, sin recargar. Sin JavaScript el mismo enlace navega a la
// página completa del detalle, así el comportamiento nunca se pierde.
(function () {

    const modal = document.getElementById('detalle-modal');

    if (!modal) {
        return;
    }

    const cuerpo = document.getElementById('detalle-modal-body');
    let focoPrevio = null;
    let peticion = null;

    function abrir() {
        focoPrevio = document.activeElement;

        modal.classList.add('abierto');
        modal.setAttribute('aria-hidden', 'false');
        document.body.classList.add('detalle-abierto');

        const cerrar = modal.querySelector('.detail-modal-bar .icon-btn');

        if (cerrar) {
            cerrar.focus();
        }
    }

    function cerrar() {
        modal.classList.remove('abierto');
        modal.setAttribute('aria-hidden', 'true');
        document.body.classList.remove('detalle-abierto');

        cuerpo.innerHTML = '';

        if (focoPrevio && typeof focoPrevio.focus === 'function') {
            focoPrevio.focus();
        }
    }

    function mostrarCargando() {
        cuerpo.innerHTML = '<div class="detail-modal-spinner">' +
            '<i class="bi bi-arrow-repeat"></i><span>Cargando el detalle…</span></div>';
    }

    function mostrarError() {
        cuerpo.innerHTML = '<div class="table-empty">' +
            '<i class="bi bi-exclamation-circle"></i>' +
            '<p>No se pudo abrir el detalle. Inténtalo de nuevo.</p></div>';
    }

    document.addEventListener('click', function (evento) {

        if (evento.target.closest('[data-cerrar-detalle]')) {
            cerrar();
            return;
        }

        const enlace = evento.target.closest('[data-detalle-url]');

        if (!enlace) {
            return;
        }

        // Ctrl, Shift o el botón central siguen abriendo la página completa.
        if (evento.ctrlKey || evento.metaKey || evento.shiftKey || evento.button !== 0) {
            return;
        }

        evento.preventDefault();

        abrir();
        mostrarCargando();

        if (peticion) {
            peticion.abort();
        }

        peticion = new AbortController();

        fetch(enlace.dataset.detalleUrl, {
            headers: { 'X-Requested-With': 'XMLHttpRequest' },
            signal: peticion.signal
        })
            .then(function (respuesta) {

                // La sesión caducó y el servidor mandó al inicio de sesión.
                if (respuesta.redirected) {
                    window.location.href = respuesta.url;
                    return null;
                }

                if (!respuesta.ok) {
                    throw new Error('HTTP ' + respuesta.status);
                }

                return respuesta.text();

            })
            .then(function (html) {
                if (html !== null) {
                    cuerpo.innerHTML = html;
                }
            })
            .catch(function (error) {
                if (error.name !== 'AbortError') {
                    mostrarError();
                }
            });
    });

    document.addEventListener('keydown', function (evento) {
        if (evento.key === 'Escape' && modal.classList.contains('abierto')) {
            cerrar();
        }
    });
})();

// Campo único con sugerencias: reemplaza al par "buscador + lista" del
// formulario de venta. Se escribe y la lista se filtra sola; al elegir con el
// mouse, con Enter o al salir con una sola coincidencia, el propio campo se
// llena con el texto elegido y el <select> oculto guarda el id que se envía.
(function () {

    const combos = document.querySelectorAll('[data-combo]');

    if (combos.length === 0) {
        return;
    }

    // Tope de sugerencias dibujadas: el resto se encuentra escribiendo.
    const MAXIMO = 60;

    function normalizar(texto) {
        return String(texto || '')
            .toLowerCase()
            .normalize('NFD')
            .replace(/[^a-z0-9 ]/g, '')
            .replace(/\s+/g, ' ')
            .trim();
    }

    function textoDe(opcion) {
        return String(opcion.textContent || '').replace(/\s+/g, ' ').trim();
    }

    combos.forEach(function (combo) {

        const campo = combo.querySelector('.combo-campo');
        const select = combo.querySelector('.combo-valor');
        const lista = combo.querySelector('.combo-lista');
        const limpiar = combo.querySelector('.combo-limpiar');

        if (!campo || !select || !lista) {
            return;
        }

        const opciones = Array.prototype.filter.call(select.options, function (opcion) {
            return opcion.value !== '';
        });

        let visibles = [];
        let activo = -1;

        function elegida() {
            return opciones.filter(function (opcion) {
                return opcion.value === select.value;
            })[0] || null;
        }

        // Refleja en el campo de texto lo que está elegido en el <select>.
        function sincronizar() {
            const opcion = elegida();

            campo.value = opcion ? textoDe(opcion) : '';

            if (limpiar) {
                limpiar.hidden = !opcion;
            }
        }

        function abrir() {
            lista.hidden = false;
            campo.setAttribute('aria-expanded', 'true');
        }

        function cerrar() {
            lista.hidden = true;
            campo.setAttribute('aria-expanded', 'false');
            activo = -1;
        }

        function marcar(indice) {
            const items = lista.querySelectorAll('.combo-opcion');

            Array.prototype.forEach.call(items, function (item, i) {
                item.classList.toggle('activa', i === indice);
            });

            activo = indice;

            if (items[indice]) {
                items[indice].scrollIntoView({ block: 'nearest' });
            }
        }

        function pintar(filtro) {
            const termino = normalizar(filtro);
            const elegidoId = select.value;

            visibles = opciones.filter(function (opcion) {
                const texto = normalizar(textoDe(opcion) + ' ' + (opcion.dataset.texto || ''));
                return termino.length === 0 || texto.indexOf(termino) >= 0;
            }).slice(0, MAXIMO);

            lista.innerHTML = '';
            activo = -1;

            if (visibles.length === 0) {
                const vacio = document.createElement('li');
                vacio.className = 'combo-vacio';
                vacio.textContent = 'Sin coincidencias';
                lista.appendChild(vacio);
                return;
            }

            visibles.forEach(function (opcion, i) {
                const item = document.createElement('li');

                item.className = 'combo-opcion' + (opcion.value === elegidoId ? ' elegida' : '');
                item.setAttribute('role', 'option');
                item.dataset.indice = i;
                item.textContent = textoDe(opcion);

                lista.appendChild(item);
            });

            // Si lo escrito ya es una opción completa, queda marcada.
            const exacta = visibles.findIndex(function (opcion) {
                return normalizar(textoDe(opcion)) === termino;
            });

            if (exacta >= 0) {
                marcar(exacta);
            }
        }

        function elegir(opcion) {
            if (!opcion) {
                return;
            }

            select.value = opcion.value;
            sincronizar();

            // El resto del formulario (por ejemplo, el precio) se entera del cambio.
            select.dispatchEvent(new Event('change', { bubbles: true }));

            cerrar();
        }

        // Al escribir se limpia la selección anterior y se filtra la lista: el
        // campo es a la vez el buscador y el valor elegido.
        campo.addEventListener('input', function () {
            select.value = '';

            if (limpiar) {
                limpiar.hidden = true;
            }

            pintar(campo.value);
            abrir();
        });

        campo.addEventListener('focus', function () {
            const opcion = elegida();

            // Con algo ya elegido, lo escrito se reemplaza al teclear.
            if (opcion) {
                campo.select();
            }

            pintar(campo.value);
            abrir();
        });

        campo.addEventListener('keydown', function (evento) {

            if (evento.key === 'ArrowDown' || evento.key === 'ArrowUp') {
                evento.preventDefault();

                if (lista.hidden) {
                    pintar(campo.value);
                    abrir();
                }

                const total = lista.querySelectorAll('.combo-opcion').length;

                if (total === 0) {
                    return;
                }

                if (evento.key === 'ArrowDown') {
                    marcar(activo + 1 >= total ? 0 : activo + 1);
                } else {
                    marcar(activo <= 0 ? total - 1 : activo - 1);
                }

                return;
            }

            if (evento.key === 'Enter' && !lista.hidden) {
                evento.preventDefault();

                const opcion = visibles[activo] || visibles[0];

                if (opcion) {
                    elegir(opcion);
                }

                return;
            }

            if (evento.key === 'Escape') {
                cerrar();
                sincronizar();
            }
        });

        // Al salir del campo: si queda una sola coincidencia, se elige sola y el
        // campo se actualiza sin tener que abrir la lista. Si no, se restaura lo
        // que ya estaba elegido.
        campo.addEventListener('blur', function () {
            if (visibles.length === 1) {
                elegir(visibles[0]);
            } else if (visibles.length > 0 && activo >= 0) {
                elegir(visibles[activo]);
            } else {
                sincronizar();
                cerrar();
            }
        });

        // mousedown (y no click) para que el campo no pierda el foco al elegir.
        lista.addEventListener('mousedown', function (evento) {
            const item = evento.target.closest('.combo-opcion');

            if (!item) {
                return;
            }

            evento.preventDefault();

            const opcion = visibles[Number(item.dataset.indice)];

            if (opcion) {
                elegir(opcion);
            }
        });

        if (limpiar) {
            limpiar.addEventListener('click', function () {
                select.value = '';
                campo.value = '';
                limpiar.hidden = true;

                select.dispatchEvent(new Event('change', { bubbles: true }));

                campo.focus();
                pintar('');
                abrir();
            });
        }

        // Al volver de una validación fallida, el cliente o producto elegido
        // sigue escrito en el campo.
        sincronizar();
    });
})();
