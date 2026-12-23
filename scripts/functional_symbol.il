;; IC6.1.8. Load-only. All drawing coordinates below are in 1/16 user units.
;; No library, view or Cadence preference is changed by loading the file.
procedure(vsyP(x y) list(x/16.0 y/16.0))
procedure(vsyLine(cv points)
  unless(dbCreateLine(cv '("device" "drawing") points) error("Symbol stroke failed")))
procedure(vsyEdge(cv x y a b)
  vsyLine(cv list(vsyP(x y) vsyP(a b))))
procedure(vsyBubble(cv x y)
  unless(dbCreateEllipse(cv '("device" "drawing")
      list(vsyP(x-1 y-1) vsyP(x+1 y+1))) error("Output bubble failed")))
procedure(vsyWidth(names)
  let((w)
    w=0
    foreach(n names w=max(w strlen(n)))
    w))
procedure(vsyName(cv name x y just)
  unless(schCreateSymbolLabel(cv vsyP(x y) "pin name" name just "R0" "stick" 0.0625 "normalLabel")
    error("Cannot label %s" name)))
procedure(vsyPort(cv src name x y ex ey)
  let((p n term fig orig)
    orig=dbFindTermByName(src name)
    p=vsyP(x y)
    unless(orig && x==round(x) && y==round(y) error("Bad pin %s" name))
    foreach(old cv~>terminals
      when(equal(centerBox(car(old~>pins)~>fig~>bBox) p) error("Coincident pin %s" name)))
    n=dbCreateNet(cv name)
    term=dbCreateTerm(n name orig~>direction)
    when(orig~>net~>sigType && n~>sigType!=orig~>net~>sigType
      n~>sigType=orig~>net~>sigType)
    fig=dbCreateRect(cv '("pin" "drawing") list(vsyP(x-0.4 y-0.4) vsyP(x+0.4 y+0.4)))
    unless(dbCreatePin(n fig name term) error("Cannot create pin %s" name))
    vsyEdge(cv x y ex ey)))
procedure(vsyText(cv text x y)
  when(text && strlen(text)>0
    unless(dbCreateLabel(cv '("annotate" "drawing") vsyP(x y) text
      "centerCenter" "R0" "stick" 0.075) error("Cannot place title"))))

;; Names on the outside of the body never share space with the polarity marks.
procedure(vsyLead(cv src name x y edge)
  vsyPort(cv src name x y edge y)
  if(x<edge then vsyName(cv name x+0.65 y+0.38 "lowerLeft")
            else vsyName(cv name x-0.65 y+0.38 "lowerRight")))
procedure(vsyFinish(cv src left right h px py hi lo)
  let((north south)
    north=if(hi then h+2 else h)
    south=if(lo then -h-2 else -h)
    foreach(s '(1 -1)
      let((name)
        name=if(s==1 then hi else lo)
        when(name
          vsyPort(cv src name px s*(h+2) px s*py)
          vsyName(cv name px-0.65 s*(h+1.1) "centerRight"))))
    unless(schCreateSymbolLabel(cv vsyP(if(hi then px+0.8 else 0) h+1.1) "instance label" "[@instanceName]"
           if(hi then "centerLeft" else "centerCenter") "R0" "stick" 0.0625 "NLPLabel") error("Instance name failed"))
    unless(dbCreateRect(cv '("instance" "drawing") list(vsyP(left south) vsyP(right north)))
      error("Cannot make selection box"))))
;; Round outward in pairs so even pin counts never shift off the grid.
procedure(vsyYs(count)
  let((rows d)
    for(k 0 count-1
      d=count-1-2*k
      rows=cons(if(d<0 then -ceiling(-1.5*d) else ceiling(1.5*d)) rows))
    reverse(rows)))

;; Compact block, positive or negative edge flip-flop, or 2:1 mux.
;; Flip-flop: data first, clock last. Mux: I0,I1,select.
procedure(vsyBlock(cv src kind inputs outputs hi lo title)
  let((w h ys y flip mux neg inset l r)
    flip=member(kind '("dff" "dffn"))
    neg=kind=="dffn"
    mux=kind=="mux2"
    h=max(4 2+car(vsyYs(max(length(inputs) length(outputs)))))
    w=max(5 ceiling(0.65*strlen(title)+if(flip || mux then 3 else 1.5)))
    l=if(inputs then -w-vsyWidth(inputs)-2-if(neg then 2 else 0) else -w)
    r=if(outputs then w+vsyWidth(outputs)+2 else w)
    inset=if(mux then 2 else 0)
    vsyLine(cv list(vsyP(-w h) vsyP(w h-inset) vsyP(w -h+inset) vsyP(-w -h) vsyP(-w h)))
    ys=vsyYs(length(inputs))
    foreach(n inputs
      y=car(ys)
      if(flip && !cdr(ys) then
        vsyLead(cv src n l y if(neg then -w-2 else -w))
        when(neg vsyBubble(cv -w-1 y))
        vsyLine(cv list(vsyP(-w y+1.2) vsyP(-w+1.8 y) vsyP(-w y-1.2)))
      else
        vsyLead(cv src n l y -w))
      ys=cdr(ys))
    ys=vsyYs(length(outputs))
    foreach(n outputs vsyLead(cv src n r car(ys) w) ys=cdr(ys))
    when(mux
      vsyText(cv "0" -w+1.45 3)
      vsyText(cv "1" -w+1.45 0))
    vsyText(cv title if(flip || mux then 0.65 else 0) 0)
    vsyFinish(cv src l r h 0 h-inset/2.0 hi lo)))

;; Right-facing triangle. First two inputs are + and - (electrical roles).
procedure(vsyTriangle(cv src kind inputs outputs hi lo title)
  let((amp neg w h l r ys yp ym m)
    amp=kind=="opamp"
    neg=kind=="inv"
    ys=if(amp && oddp(length(inputs)) then
      for(k 0 length(inputs)-1 ys=cons(1-length(inputs)+2*k ys))
      ys
    else vsyYs(length(inputs)))
    h=if(amp then max(6 car(ys)+2) else 4)
    w=if(amp then max(6 ceiling(0.75*strlen(title)+3.0)) else 4)
    l=-w-max(3 vsyWidth(inputs)+1)
    r=w+max(3 vsyWidth(outputs)+1)+if(neg then 2 else 0)
    vsyLine(cv list(vsyP(-w h) vsyP(w 0) vsyP(-w -h) vsyP(-w h)))
    if(amp then
      yp=car(setof(v reverse(ys) v>0))
      ym=-yp
      m=-w+1.75
      vsyLead(cv src car(inputs) l yp -w)
      vsyLead(cv src cadr(inputs) l ym -w)
      foreach(y list(yp ym) vsyEdge(cv m-0.85 y m+0.85 y))
      vsyEdge(cv m yp-0.85 m yp+0.85)
      ys=setof(v ys v!=yp && v!=ym)
      foreach(n cddr(inputs) vsyLead(cv src n l car(ys) -w) ys=cdr(ys))
      vsyText(cv title -0.4 0)
    else
      vsyLead(cv src car(inputs) l 0 -w))
    when(neg vsyBubble(cv w+1 0))
    vsyLead(cv src car(outputs) r 0 if(neg then w+2 else w))
    vsyFinish(cv src l r h 0 h/2.0 hi lo)))

;; AND: sampled semicircle. OR: two quadratic flanks and concave input edge.
;; XOR carries a second, offset input arc. Only inverting functions have a bubble.
procedure(vsyArcX(w h y) -w+1.6*(1.0-y*y/(h*h*1.0)))
procedure(vsyGate(cv src kind inputs outputs hi lo)
  let((isAnd inv extra w h l r rows y py px arc contour a u)
    isAnd=member(kind '("and" "nand"))
    inv=member(kind '("nand" "nor" "xnor"))
    extra=member(kind '("xor" "xnor"))
    rows=vsyYs(length(inputs))
    h=max(4 car(rows)+2)
    w=max(5 h)
    l=-w-max(3 vsyWidth(inputs)+2)-if(extra then 1 else 0)
    r=w+max(3 vsyWidth(outputs)+2)+if(inv then 2 else 0)
    if(isAnd then
      contour=list(vsyP(-w -h))
      for(i 0 40
        a=(i-20)*3.141592653589793/40.0
        contour=cons(vsyP(w-h+h*cos(a) h*sin(a)) contour))
      vsyLine(cv cons(vsyP(-w -h) cons(vsyP(-w h) contour)))
      px=0
      py=h
    else
      foreach(s '(-1 1)
        contour=nil
        for(i 0 32
          u=i/32.0
          contour=cons(vsyP(-w+2*w*u s*h*(1.0-u*u)) contour))
        vsyLine(cv contour))
      foreach(offset if(extra then '(0 1.3) else '(0))
        arc=nil
        for(i 0 8*h
          y=i/4.0-h
          arc=cons(vsyP(vsyArcX(w h y)-offset y) arc))
        vsyLine(cv arc))
      px=0
      u=(px+w)/(2.0*w)
      py=h*(1.0-u*u))
    foreach(n inputs
      y=car(rows)
      vsyLead(cv src n l y if(isAnd then -w else vsyArcX(w h y)))
      rows=cdr(rows))
    when(inv vsyBubble(cv w+1 0))
    vsyLead(cv src car(outputs) r 0 if(inv then w+2 else w))
    vsyFinish(cv src l r h px py hi lo)))

;; Only scalar, single-access ports. The caller identifies the function and roles.
procedure(vsyInterface(src other)
  let((b)
    unless(length(src~>terminals)==length(other~>terminals) &&
           equal(schGetPinOrder(src) schGetPinOrder(other))
      error("Port count/order differs on %s/%s" other~>libName other~>cellName))
    foreach(a src~>terminals
      b=dbFindTermByName(other a~>name)
      unless(b && b~>direction==a~>direction && b~>numBits==a~>numBits &&
             b~>net~>sigType==a~>net~>sigType && length(b~>pins)==1
        error("Interface mismatch or multiple access points at %s" a~>name)))
    t))

procedure(vsyRoles(src kind ins outs hi lo)
  let((names used term n m)
    n=length(ins) m=length(outs)
    unless(case(kind
      ("block" n+m>0)
      (("dff" "dffn") n==2 && m==1)
      ("mux2" n==3 && m==1)
      (("inv" "buf") n==1 && m==1)
      (("opamp" "and" "nand" "or" "nor" "xor" "xnor") n>=2 && m==1)
      (t nil))
      error("Unsupported function or port count: %L, in=%d out=%d" kind n m))
    names=append(append(ins outs) append(when(hi list(hi)) when(lo list(lo))))
    unless(length(names)==length(src~>terminals) error("Provide every source terminal exactly once"))
    foreach(name names
      when(member(name used) error("Duplicate port %s" name))
      used=cons(name used)
      term=dbFindTermByName(src name)
      unless(term && term~>numBits==1 && length(term~>pins)==1 &&
             !rexMatchp("[<>]" name) && !member(term~>isOverbar list("on" t))
        error("Missing / bus / overbar / multi-access port %L: use custom drawing" name))
      when(member(name list(hi lo)) && term~>direction=="output" error("Output used as supply: %s" name))
      when(member(name ins) && !member(term~>direction '("input" "inputOutput"))
        error("Expected a left-side input at %s" name))
      when(member(name outs) && !member(term~>direction '("output" "inputOutput"))
        error("Expected a right-side output at %s" name))
      when(member(upperCase(name) '("VDD" "VDD!")) && name!=hi error("VDD must be above"))
      when(member(upperCase(name) '("VSS" "VSS!")) && name!=lo error("VSS must be below")))
    t))

procedure(vsyOverlap(a b)
  xCoord(car(a))<xCoord(cadr(b)) && xCoord(car(b))<xCoord(cadr(a)) &&
  yCoord(car(a))<yCoord(cadr(b)) && yCoord(car(b))<yCoord(cadr(a)))

;; Clip a stroke segment against the interior of a label box.
procedure(vsyCuts(a b box)
  let((near far p delta low high)
    near=0.0 far=1.0
    for(axis 0 1
      p=nth(axis a)
      delta=nth(axis b)-p
      low=nth(axis car(box))+0.00001
      high=nth(axis cadr(box))-0.00001
      if(delta==0 then
        unless(low<p && p<high far=-1.0)
      else
        near=max(near (if(delta>0 then low else high)-p)/delta)
        far=min(far (if(delta>0 then high else low)-p)/delta)))
    near<far))

procedure(vsyCheck(cv src kind ins outs hi lo)
  let((native frames box strokes labs bubbles p seen)
    vsyInterface(src cv)
    native=schSymbolToPinList(cv~>libName cv~>cellName cv~>viewName)
    unless(native && length(getq(native ports))==length(src~>terminals)
      error("Native symbol pin list invalid"))
    frames=setof(f cv~>shapes f~>objType=="rect" && f~>lpp=='("instance" "drawing"))
    unless(length(frames)==1 error("Expected a single instance box"))
    box=car(frames)~>bBox
    strokes=setof(f cv~>shapes f~>objType=="line" && f~>layerName=="device")
    labs=setof(f cv~>shapes f~>objType=="label")
    bubbles=setof(f cv~>shapes f~>objType=="ellipse")
    unless(length(bubbles)==if(member(kind '("inv" "nand" "nor" "xnor" "dffn")) then 1 else 0)
      error("Inversion marker mismatch"))
    unless(length(setof(f labs f~>labelType=="NLPLabel" && f~>theLabel=="[@instanceName]"))==1
      error("Expected a dynamic instance name"))
    unless(length(strokes)==length(src~>terminals)+case(kind
        (("opamp" "xor" "xnor") 4)
        (("or" "nor") 3)
        (("dff" "dffn") 2)
        (t 1))
      error("Unexpected device outline for %s" kind))
    foreach(term cv~>terminals
      p=centerBox(car(term~>pins)~>fig~>bBox)
      when(member(p seen) error("Pins overlap"))
      seen=cons(p seen)
      foreach(u p
        when(abs(16.0*u-round(16.0*u))>0.000001 error("Off-grid pin %s" term~>name)))
      unless(length(setof(f strokes equal(p car(f~>points))))==1 error("Bad lead on %s" term~>name))
      unless(cond((term~>name==hi yCoord(p)==yCoord(cadr(box)) && yCoord(p)>0)
                (term~>name==lo yCoord(p)==yCoord(car(box)) && yCoord(p)<0)
                (member(term~>name ins) xCoord(p)==xCoord(car(box)))
                (member(term~>name outs) xCoord(p)==xCoord(cadr(box))))
        error("Unexpected pin side: %s" term~>name))
      unless(length(setof(f labs f~>theLabel==term~>name && f~>lpp=='("pin" "label")))==1
        error("Expected a single pin label on %s" term~>name))
      foreach(f labs when(vsyOverlap(f~>bBox car(term~>pins)~>fig~>bBox)
        error("Pin %s touches %s" term~>name f~>theLabel))))
    foreach(f labs
      foreach(line strokes
        foreach(map pair line~>points
          when(cdr(pair) && vsyCuts(car(pair) cadr(pair) f~>bBox)
            error("Stroke crosses label %s" f~>theLabel))))
      foreach(b bubbles when(vsyOverlap(b~>bBox f~>bBox) error("Bubble touches %s" f~>theLabel)))
      foreach(g cdr(memq(f labs))
        when(vsyOverlap(f~>bBox g~>bBox) error("Labels overlap: %s / %s" f~>theLabel g~>theLabel))))
    cv~>bBox))

;; Read-only source. Create a new view, never overwrite an existing symbol.
;; Return saved OA bBox. On validation error do not save the new view.
procedure(vsyGenerate(srcLib cell dstLib dstCell kind inputs outputs
                      @optional (title "") (hi "VDD") (lo "VSS"))
  let((src old cv target box portOrder termOrder saved)
    unless(ddGetObj(dstLib) error("Missing output library %s" dstLib))
    when(ddGetObj(dstLib dstCell "symbol") || dbFindOpenCellView(ddGetObj(dstLib) dstCell "symbol")
      error("Target symbol already exists: %s/%s" dstLib dstCell))
    unwindProtect(
      progn(
        src=dbOpenCellViewByType(srcLib cell "schematic" "" "r")
        unless(src error("No source schematic %s/%s" srcLib cell))
        unless(hi && dbFindTermByName(src hi) hi=nil)
        unless(lo && dbFindTermByName(src lo) lo=nil)
        when(kind=="block" && !inputs && !outputs
          foreach(a src~>terminals
            unless(member(a~>name list(hi lo))
              case(a~>direction
                ("input" inputs=cons(a~>name inputs))
                ("output" outputs=cons(a~>name outputs))
                (t error("Explicitly place bidirectional port %s" a~>name)))))
          inputs=sort(inputs 'alphalessp)
          outputs=sort(outputs 'alphalessp))
        when(title==""
          case(kind
            ("block" title=cell)
            (("dff" "dffn") title="DFF")
            ("mux2" title="MUX")))
        vsyRoles(src kind inputs outputs hi lo)
        when(ddGetObj(srcLib cell "symbol")
          old=dbOpenCellViewByType(srcLib cell "symbol" "" "r")
          unless(old error("Cannot inspect previous symbol"))
          vsyInterface(src old))
        when(ddGetObj(dstLib dstCell "schematic") && (srcLib!=dstLib || cell!=dstCell)
          target=dbOpenCellViewByType(dstLib dstCell "schematic" "" "r")
          unless(target error("Cannot inspect destination schematic"))
          vsyInterface(src target))
        portOrder=or(old && old~>portOrder src~>portOrder)
        termOrder=or(old && old~>termOrder src~>termOrder)
        cv=dbOpenCellViewByType(dstLib dstCell "symbol" "schematicSymbol" "w")
        unless(cv error("Cannot open destination"))
        case(kind
          (("block" "dff" "dffn" "mux2") vsyBlock(cv src kind inputs outputs hi lo title))
          (("opamp" "inv" "buf") vsyTriangle(cv src kind inputs outputs hi lo title))
          (t vsyGate(cv src kind inputs outputs hi lo)))
        when(portOrder cv~>portOrder=portOrder)
        when(termOrder cv~>termOrder=termOrder)
        unless(equal(termOrder cv~>termOrder) && equal(portOrder cv~>portOrder)
          error("Stored order differs from source"))
        box=vsyCheck(cv src kind inputs outputs hi lo)
        saved=dbSave(cv)
        unless(saved error("Cannot save symbol"))
        box)
      progn(
        when(cv if(saved then dbClose(cv) else dbPurge(cv)))
        when(old dbClose(old))
        when(target dbClose(target))
        when(src dbClose(src))))))
