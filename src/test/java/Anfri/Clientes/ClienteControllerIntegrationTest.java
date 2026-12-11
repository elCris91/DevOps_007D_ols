package Anfri.Clientes;

import Anfri.Clientes.Config.RequestLoggingFilter;
import Anfri.Clientes.Repository.ClienteRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.notNullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
class ClienteControllerIntegrationTest {

    @Autowired
    private WebApplicationContext webApplicationContext;

    @Autowired
    private RequestLoggingFilter requestLoggingFilter;

    @Autowired
    private ClienteRepository clienteRepository;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        clienteRepository.deleteAll();
        mockMvc = MockMvcBuilders.webAppContextSetup(webApplicationContext)
                .addFilters(requestLoggingFilter)
                .build();
    }

    @Test
    void flujoCrudCompleto_DeberiaResponderCorrectamenteYGenerarCorrelationId() throws Exception {
        String crearPayload = """
                {
                  "nombre": "Diego Silva",
                  "correo": "diego.silva@duocuc.cl",
                  "telefono": "912345678"
                }
                """;

        MvcResult created = mockMvc.perform(post("/api/v1/clientes")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(crearPayload))
                .andExpect(status().isCreated())
                .andExpect(header().exists(RequestLoggingFilter.CORRELATION_HEADER))
                .andExpect(jsonPath("$.id", notNullValue()))
                .andExpect(jsonPath("$.nombre").value("Diego Silva"))
                .andReturn();

        String body = created.getResponse().getContentAsString();
        int idStart = body.indexOf("\"id\":") + 5;
        int idEnd = body.indexOf(',', idStart);
        String id = body.substring(idStart, idEnd).trim();

        mockMvc.perform(get("/api/v1/clientes"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)));

        mockMvc.perform(get("/api/v1/clientes/" + id)
                        .header(RequestLoggingFilter.CORRELATION_HEADER, "trace-test-123"))
                .andExpect(status().isOk())
                .andExpect(header().string(RequestLoggingFilter.CORRELATION_HEADER, "trace-test-123"))
                .andExpect(jsonPath("$.correo").value("diego.silva@duocuc.cl"));

        String actualizarPayload = """
                {
                  "nombre": "Diego Silva Actualizado",
                  "correo": "diego.actualizado@duocuc.cl",
                  "telefono": "987654321"
                }
                """;

        mockMvc.perform(put("/api/v1/clientes/" + id)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(actualizarPayload))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nombre").value("Diego Silva Actualizado"));

        mockMvc.perform(delete("/api/v1/clientes/" + id))
                .andExpect(status().isNoContent());

        mockMvc.perform(get("/api/v1/clientes/" + id))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.status").value(404));
    }

    @Test
    void crearClienteInvalido_DeberiaRetornar400BadRequest() throws Exception {
        String invalidoPayload = """
                {
                  "nombre": "",
                  "correo": "no-es-correo",
                  "telefono": "123"
                }
                """;

        mockMvc.perform(post("/api/v1/clientes")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(invalidoPayload))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.message", containsString("correo")));
    }

    @Test
    void crearClienteCorreoDuplicado_DeberiaRetornar409Conflict() throws Exception {
        String payload = """
                {
                  "nombre": "Cliente Uno",
                  "correo": "duplicado@duocuc.cl",
                  "telefono": "911111111"
                }
                """;

        mockMvc.perform(post("/api/v1/clientes")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(payload))
                .andExpect(status().isCreated());

        mockMvc.perform(post("/api/v1/clientes")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(payload))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.status").value(409));
    }
}
