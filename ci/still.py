import sys
root=sys.argv[1]
p=root+'/Devkit/desktop/Sources/LoomDesktop/main.swift'
s=open(p).read()
s=s.replace('perform(Desktop.steps[Int(index)])','perform(Desktop.steps[Int(index)])',1)
s=s.replace('''            guard Int(index) < Desktop.steps.count else { return false }''','''            if let still = Desktop.still {
                guard Int(index) < Desktop.stillFrames else { return false }
                still.play(Int(index))
                return true
            }
            guard Int(index) < Desktop.steps.count else { return false }''',1)
s=s.replace('''        Desktop.bench = bench
''','''        if options.shot == nil { Desktop.bench = bench } else { Desktop.still = bench; Desktop.stillFrames = options.frames }
''',1)
s=s.replace('''    Desktop.screen?.frame(CGSize(width: Double(width), height: Double(height)), scale: Double(scale), time: time + Desktop.ahead)''','''    if let still = Desktop.still { return still.draw(Double(scale)) }
    Desktop.screen?.frame(CGSize(width: Double(width), height: Double(height)), scale: Double(scale), time: time + Desktop.ahead)''',1)
s=s.replace('''    static var bench: Bench?''','''    static var bench: Bench?
    static var still: Bench?
    static var stillFrames = 0''',1)
assert s.count('still')>=8, s.count('still')
open(p,'w').write(s)
p=root+'/Devkit/desktop/Sources/LoomDesktop/Bench.swift'
s=open(p).read()
s=s.replace('''    private func finish() {''','''    private var played = 0
    func play(_ step: Int) {
        scenario.step(self, step)
        played = step + 1
    }
    func draw(_ scale: Double) { screen.frame(size, scale: scale, time: Double(played) / 120) }

    private func finish() {''',1)
open(p,'w').write(s)
