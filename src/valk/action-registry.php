<?php

final class ValkActionRegistry
{
    private $actions;

    public function __construct(array $actions)
    {
        $this->actions = $actions;
    }

    public function resolve($name)
    {
        if (!is_string($name) || $name === '' || !isset($this->actions[$name])) {
            return null;
        }

        $action = $this->actions[$name];
        $required = ['name', 'callable', 'access', 'method', 'required', 'csrf', 'authorizer'];
        foreach ($required as $field) {
            if (!array_key_exists($field, $action)) {
                throw new RuntimeException('Registro de acción incompleto.');
            }
        }

        return $action;
    }
}
