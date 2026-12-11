package Anfri.Clientes.Exception;

public class ClienteNotFoundException extends RuntimeException {

    public ClienteNotFoundException(Integer id) {
        super("Cliente no encontrado con id: " + id);
    }
}
