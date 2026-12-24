<?php
class SqlServer{
    private $Host;
    private $Nombre;
    private $Usuario;
    private $Password;
    private $Port;
    private $Procedure;
    private $Variables;
    /** Conexiones abiertas en esta petición: abrir una por consulta es lo más lento de las consultas cortas. */
    private static $Conexiones = [];

    public function __construct($Capsule){
        $this->Host     = $Capsule['Host'];
        $this->Nombre   = $Capsule['Nombre'];
        $this->Usuario  = $Capsule['Usuario'];
        $this->Password = $Capsule['Password'];
        $this->Port     = $Capsule['Port'];
        $this->Procedure    = $Capsule['Procedure'];
        $this->Variables    = $Capsule['Variables'];
    }
    public function Ejecutar(){

        $Params = [];
        $Vars = '';
        foreach($this->Variables as $Key => $Value){
            $Vars .= '@' . $Key . '= ? ,';
            $Params[] = $Value;
        }
        $Vars = (($Vars != '') ? substr($Vars, 0, -1) :  '' );

        $Server = $this->Host;
        if ($this->Port !== '' && strpos($Server, ',') === false) {
            $Server .= ',' . $this->Port;
        }

        $ConnInfo = array( 'UID'=> $this->Usuario,
            'PWD'       =>  $this->Password,
            'Database'  =>  $this->Nombre,
            'CharacterSet' => 'UTF-8'
        );
        if (getenv('APP_ENV') === 'local') {
            $ConnInfo['Encrypt'] = true;
            $ConnInfo['TrustServerCertificate'] = true;
        }
        $Clave = md5(serialize([$Server, $ConnInfo]));
        $Conexion = self::$Conexiones[$Clave] ?? null;
        if (!$Conexion) {
            $Conexion = sqlsrv_connect($Server, $ConnInfo);
            if ($Conexion) {
                self::$Conexiones[$Clave] = $Conexion;
            }
        }
        //$Conexion = mssql_connect($this->Host, $this->Usuario, $this->Password);

        $terrors = '';
        $Call = ' exec '.$this->Procedure.' '.$Vars.' ';
        $Options = array('SendStreamParamsAtExec' => 0);
        $Stmt = sqlsrv_query($Conexion, $Call, $Params, $Options);

        if ($Stmt === false){

            if( ($errors = sqlsrv_errors() ) != null) {
                foreach( $errors as $error ) {
                    $terrors .= 'SQLSTATE: '.$error[ 'SQLSTATE'].'<br>';
                    $terrors .= 'code: '.$error[ 'code'].'<br>';
                    $terrors .= 'message: '.$error[ 'message'].'<br>';
                }
            }
            // Tras un error se descarta: la siguiente consulta parte con una conexión limpia.
            unset(self::$Conexiones[$Clave]);
            sqlsrv_close($Conexion);
	        return $terrors;
        }
        $Output = [];
        while ($Row = sqlsrv_fetch_array($Stmt, SQLSRV_FETCH_ASSOC)) {
            $Output[] = $Row;
        }
        sqlsrv_free_stmt($Stmt);

        return $Output;
    }
    /* TODO: encapsular error para enviar watchdog */
    public function Error(){

    }
}
