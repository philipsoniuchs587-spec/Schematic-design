;; IC6.1.8, load only. Example: vtestWires("SymbolTrial" '("Amp" "Nand") "Pins01")
;; Requires only scalar symbols with a single instance/drawing selection box.
;; Test pins are on separate nets. This is a connectivity test, not a testbench.
procedure(vtestConnect(cv inst term box)
  let((pt tip a b dx dy orient name dir)
    unless(length(term~>pins)==1 && car(term~>pins)~>fig && term~>numBits==1
      error("Need one scalar pin on %s.%s" inst~>name term~>name))
    pt=centerBox(car(term~>pins)~>fig~>bBox)
    ;; Determine the outward normal on the master, then transform both ends.
    tip=cond(
      (car(pt)==caar(box)   list(car(pt)-0.375 cadr(pt)))
      (car(pt)==caadr(box)  list(car(pt)+0.375 cadr(pt)))
      (cadr(pt)==cadar(box) list(car(pt) cadr(pt)-0.375))
      (cadr(pt)==cadadr(box) list(car(pt) cadr(pt)+0.375))
      (t error("Pin off selection edge: %s.%s %L %L" inst~>name term~>name pt box)))
    a=dbTransformPoint(pt inst~>transform)
    b=dbTransformPoint(tip inst~>transform)
    foreach(x a
      unless(abs(x*16.0-round(x*16.0))<0.000001
        error("Off-grid pin %s.%s %L" inst~>name term~>name a)))
    dir=term~>direction
    dx=car(b)-car(a)
    dy=cadr(b)-cadr(a)
    when(dir=="output" dx=-dx dy=-dy)
    orient=cond((dx<0 "R0") (dx>0 "MY") (dy>0 "R270") (dy<0 "R90"))
    name=strcat(inst~>name "_" term~>name)
    unless(orient && schCreatePin(cv nil name dir nil b orient)
      error("Cannot create %s at %L" name b))
    unless(schCreateWire(cv "draw" "full" list(a b) 0.0 0.0 0.0)
      error("Cannot wire %s %L to %L" name a b))))

;; Read-only. Also callable in a separate IC process after reopening the parent.
procedure(vtestWireCheck(cv expectedInstances expectedPins)
  let((devices links port name n)
    n=0
    devices=setof(i cv~>instances i~>libName==cv~>libName && i~>viewName=="symbol")
    unless(length(devices)==expectedInstances && length(cv~>terminals)==expectedPins &&
           length(cv~>nets)==expectedPins
      error("Unexpected totals: %d devices, %d ports, %d nets"
            length(devices) length(cv~>terminals) length(cv~>nets)))
    foreach(i devices
      unless(length(i~>instTerms)==length(i~>master~>terminals)
        error("Missing connections on %s" i~>name))
      foreach(term i~>master~>terminals
        name=strcat(i~>name "_" term~>name)
        links=setof(it i~>instTerms it~>term~>name==term~>name)
        port=dbFindTermByName(cv name)
        unless(length(links)==1 && port && port~>direction==term~>direction &&
               port~>net && port~>net~>name==name && car(links)~>net==port~>net
          error("Wrong net or direction at %s.%s; expected %s" i~>name term~>name name))
        n=n+1))
    unless(n==expectedPins error("Pin count mismatch %d vs %d" n expectedPins))
    printf("TEST %s: %d instances, %d separate pin-to-port connections verified\n"
           cv~>cellName expectedInstances n)
    t))

procedure(vtestWires(lib cells testCell @optional (orients '("R0" "MY" "MX" "R90")))
  let((cv master boxes inst index pins y x step box check)
    unless(cells && orients && ddGetObj(lib) && !ddGetObj(lib testCell)
      error("Supply existing symbols and a new scratch cell name: %s/%s" lib testCell))
    foreach(cell cells
      unless(ddGetObj(lib cell "symbol") error("Missing symbol %s/%s" lib cell)))
    cv=dbOpenCellViewByType(lib testCell "schematic" "schematic" "w")
    unless(cv error("Cannot create %s/%s" lib testCell))
    index=0
    pins=0
    y=0.0
    foreach(cell cells
      master=dbOpenCellViewByType(lib cell "symbol" "" "r")
      unless(master && master~>terminals error("Empty symbol %s" cell))
      boxes=setof(s master~>shapes s~>objType=="rect" && s~>layerName=="instance" && s~>purpose=="drawing")
      unless(length(boxes)==1 error("Need one selection box on %s" cell))
      x=0.0
      box=master~>bBox
      step=3.0+2.0*ceiling(max(abs(caar(box)) abs(cadar(box)) abs(caadr(box)) abs(cadadr(box))))
      y=y-step/2.0
      foreach(orient orients
        index=index+1
        inst=dbCreateInst(cv master sprintf(nil "I%d" index) list(x y) orient)
        unless(inst error("Cannot instantiate %s (%s)" cell orient))
        foreach(term master~>terminals
          vtestConnect(cv inst term car(boxes)~>bBox)
          pins=pins+1)
        x=x+step)
      y=y-step/2.0
      dbClose(master))
    check=schCheck(cv)
    printf("CHECK %s %L\n" testCell check)
    unless(equal(check '(0 0)) error("Parent schematic check failed: %L" check))
    vtestWireCheck(cv index pins)
    unless(dbSave(cv) error("Cannot save %s" testCell))
    dbClose(cv)
    cv=dbOpenCellViewByType(lib testCell "schematic" "" "r")
    vtestWireCheck(cv index pins)
    dbClose(cv)
    printf("RESULT %s/%s %d instances %d pins %L\n" lib testCell index pins orients)
    list(index pins)))
