<?php
class Steins{
    private $CoreGate;
    private $Manifest;
    public function __construct($Manifest){
        $this->Manifest = $Manifest;
        $local = constant('Entorno_DBServer') === 'LOCAL';
        $this->CoreGate = [
            'Tipo' => 'mssql',
            'Host' => ValkConfig('APP_DB_HOST', $local ? '127.0.0.1' : ''),
            'Nombre' => ValkConfig('APP_DB_NAME'),
            'Usuario' => ValkConfig('APP_DB_USER'),
            'Clave' => ValkConfig('APP_DB_PASSWORD'),
            'Port' => ValkConfig('APP_DB_PORT', $local ? '1433' : ''),
        ];
    }
    public function Gate($Gate, $DbServer, $MailServer){
    	return $this->CoreGate;
    }
    public function CoreQuery($Procedure, $Datos){
        LoadModulo($this->Manifest, ['Query']);
        $Capsula['Proc'] =  $Procedure;
        $Capsula['Var'] =  $Datos;
        $Query = new Query($this->Manifest, $this->CoreGate, $Capsula);
        return $Query->Execute();
    }
}
