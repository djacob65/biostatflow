<?php
#
# (C) CBiB / INRA - DJ - 2006
#
class nohup_Exec {

    private array $global_properties = [];
    
    public function __set($name, $value) {
        $this->global_properties[$name] = $value;
    }
    
    public function __get($name) {
        return $this->global_properties[$name] ?? null;
    }
    
    public function __isset($name) {
        return isset($this->global_properties[$name]);
    }
    
    public function __unset($name) {
        unset($this->global_properties[$name]);
    }
    
    public $period = 20;  # periode de rafraichissement (ou d'expiration) de la page web.
    public $delai  = 10;  # delai d'attente de fin Job avant de redonner la main.
    
    public $TMP;
    public $script;

    // Constructor
    function __construct($tmpdir) { $this->nohup_Exec($tmpdir); }

    function nohup_Exec($tmpdir) {
    
    
         # Positionne le répertoire d'exécution du job
         if (! isset($tmpdir) or ! is_dir($tmpdir)) {
             $this->ERRMSG = "the directory '$tmpdir' is not specified or it doesn't exist";
             return 0;
         }
         $this->TMP = $tmpdir;
    
         $this->script   = $this->TMP."/job.sh";        # shell-script contenant le process à exécuter
         $this->semap1   = $this->TMP."/semap1.in";        # semaphore d'execution en cours
         $this->semap2   = $this->TMP."/semap2.out";       # semaphore de fin d'execution
         $this->stdout   = $this->TMP."/job.stdout";    # semaphore d'execution en cours
         $this->stderr   = $this->TMP."/job.stderr";    # semaphore de fin d'execution
         $this->success  = $this->TMP."/job.success";   # semaphore de success
         $this->myshell  = '/bin/sh';                    # SHELL du script
    
          # cmd de test si fin processus
         $this->cmdpgrep = "ps -df | grep \"".$this->myshell." ".$this->script."\" | grep -v grep | awk '{ print \$2 }'";
    
         # Verifie que si presence semap1, le process est toujours vivant
         $semap1=$this->semap1;
         $cmdpgrep=$this->cmdpgrep;
         if ($this->is_running())
            if (trim(`cat $semap1`) != trim(`$cmdpgrep`)) {
              unlink($semap1);
            }
    
         # Fais le menage dans le ss-repertoire tmp : efface tous les fichiers vieux plus de 2 jours
         # A mettre dans /etc/cron.daily (cf anacron ss Linux), ou dans le crontab (UNIX)
         #$cmd="find ".$this->TMP." -type f -mtime +10 -exec rm {} \;";
         #`$cmd`;
         $this->ERRMSG='';
         return 1;
    }
    
    function is_running() {
       return is_readable($this->semap1);
    }
    
    function is_ended() {
    #   return ! $this->is_running() or is_readable($this->semap2);
       return is_readable($this->semap2);
    }
    
    function is_successed() {
       return is_readable($this->success);
    }
    
    # Attend au maximum $delai secondes, la fin du job
    function wait4end() {
       for ($i = 1; $i <= $this->delai; $i++) {
           if ($this->is_ended())
              break;
           sleep(1);
       }
       return $this->is_ended;
    }
    
    function reload_pg() {
          if (!headers_sent()) {
             echo "<META HTTP-EQUIV=\"refresh\" CONTENT=\"".$this->period."; URL=".$this->myPHP."\">";
          }
    }
    
    # On oublie le contexte precedent
    function forget() {
    
       if (is_readable($this->semap1))  unlink($this->semap1);
       if (is_readable($this->semap2))  unlink($this->semap2);
       if (is_readable($this->script))  unlink($this->script);
       if (is_readable($this->stdout))  unlink($this->stdout);
       if (is_readable($this->stderr))  unlink($this->stderr);
       if (is_readable($this->success)) unlink($this->success);
    
    }
    
    # **** Creation du script, puis soumission ****
    function submit_job($command) {
    
       # On oublie le contexte precedent
       $this->forget();
    
       if (!$fd = fopen($this->script, 'w')) {
          $this->ERRMSG="une erreur est survenue lors d'une tentative pour creer le fichier ".$this->script."<br>";
          return 1;
       }
    
       $cmd  = "#!".$this->myshell."\n\n";
       $cmd .= "export LANG=C\n";
       $cmd .= "trap \"echo '... ABORT'\" SIGTERM\n";
       $cmd .= "if [ -f /etc/bashrc ]; then\n   . /etc/bashrc 2>/dev/null\nfi\n";
    
    # **** Action principale du script ****
       $cmd .= "$command\n";
       $cmd .= "[ \$? -eq 0 ] && touch ".$this->success."\n";
    
    # **** Une fois la recherche finie, on change de semaphore ****
       $cmd .= "\n[ -f ".$this->semap1." ] && rm -f ".$this->semap1."\n";
       $cmd .= "touch ".$this->semap2."\n";
       fwrite($fd,$cmd);
       fclose($fd);
    
    # On positionne les droits d'execution
       $cmd="chmod u+x ".$this->script;
       `$cmd`;
    
    # puis on execute en arriere plan, les I/O du processus etant "detachees"
    # c.à.d redirigees ailleurs que par defaut, vers les descripteurs du processus httpd
    # Le nohup permet d'heriter du process init (pid=1) comme pere
       exec("nohup ".$this->script." 1>".$this->stdout." 2>".$this->stderr." &");
    
    # On repupere le pid du script que l'on met dans le fichier semap1
      $semap1=$this->semap1;
      $cmdpgrep=$this->cmdpgrep;
       if ($pid=trim(`$cmdpgrep`))  `echo "$pid" > $semap1`;
    
       # Attend au maximum $delai secondes, si on pense que le process a des chances de se terminer avant.
       # Sinon, au dela d'une minute c'est inutile de faire stresse davantage le pelerin et cette ligne
       # doit etre mise en commentaire
       if ($this->wait4end())
          return 0;
    
       return 2;
    
    }
    
    
    function kill_job() {
    
         # Verifie que si presence semap1, le process est toujours vivant
         $semap1=$this->semap1;
         $semap2=$this->semap2;
    
         if ($this->is_running()) {
            $tmpdir = $this->TMP;
            exec("cd $tmpdir; find ./ -name \"pid\" | xargs cat -", $list_pids);
            foreach ($list_pids as $pid) {
              `pkill -9 -P $pid`;
              `kill $pid`;
            }
            $pid = trim(`cat $semap1`);
            unlink($semap1);
           `pkill -9 -P $pid`;
           `kill $pid`;
           `echo " --- ABORT ---" >> $semap2`;
           sleep(1);
         }
    }
    
    function duration() {
       $duree=0;
       if (is_readable($this->script)) {
          $infos1 = stat($this->script);
          if ($this->is_ended()) {
             $infos2 = stat($this->semap2);
             $duree = $infos2[9] - $infos1[9];
          }
          else
             $duree = time() - $infos1[9];
       }
       return $duree;
    }
    
    function set_PHP ($myphp) {
        $this->myPHP=$myphp;
        return 0;
    }
    
    function genID() {
       return md5(uniqid(rand(),true));
    }
    
}

?>
